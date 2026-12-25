--- name: Auto Enchant
--- keywords: basic, enchant, enhance, forge enhancement, auto enhance, weapon enhancement, cape enhancement, helm enhancement, class preset
--- select[Class Preset]: Off, Equipped, Custom
--- input[Class Preset]: string, Auto
--- select[Weapon Enhancement]: None, Forge Weapon Enhancement, Lacerate, Smite, Praxis, Hero's Valiance, Arcana's Concerto, Acheron, Elysium, Dauntless, Ravenous
--- select[Cape Enhancement]: None, Forge Cape Enhancement, Absolution, Vainglory, Avarice, Penitence, Lament
--- select[Helm Enhancement]: None, Forge Helm Enhancement, Vim, Examen, Anima, Pneuma, Hearty
--- select[Base Enhancement]: None, Lucky, Wizard, Healer, Fighter, Thief, Hybrid, SpellBreaker
--- select[Awe Weapon]: No, Yes
--- input[Weapon Item]: string, Auto
--- input[Helm Item]: string, Auto
--- input[Cape Item]: string, Auto
--- input[Class Item]: string, Auto

-- Applies enhancements with the enhanceItemShop packet, the same one
-- the game client sends from its enhancement shop UI and Skua's
-- CoreAdvanced.AutoEnhance sends: %xt%zm%enhanceItemShop%room%
-- <itemID>%<enhancementItemID>%<shopID>%. Grimlite has no sender for
-- it; its users enhance through the client UI.
--
-- Targets default to the equipped item in each slot (Weapon/ar/he/co);
-- naming an item instead enhances that bag copy. A slot with a forge
-- special selected uses the forge shop on the forge map; a slot left
-- on None takes the Base Enhancement instead, from the classic shop
-- for that type (the high-level shop at level 50+, the Awe shop for
-- weapons when Awe Weapon is Yes). The class armor takes the Base
-- Enhancement. Forge specials are gated on their unlock quest
-- (bots/enhancement/00-unlock-forge-enchantment farms those), and
-- Hearty additionally on Grimskull Trolling rank 7.
--
-- Class Preset instead drives every slot from the sheet template for
-- a class (lib/class-presets.lua, generated from the All Classes
-- Forge Enhancements sheet): Equipped uses the worn class, Custom
-- the class named in the Class Preset input. Sheet values are
-- preferences in order: the first unlocked forge special wins, Awe
-- Blast/Health Vamp/Mana Vamp need the Awe unlock (quest 2937), and a
-- plain base stat (Luck/Wizard/Healer/Fighter) means that type's
-- classic enhancement. The class armor takes the row's base stat.
-- Where the sheet gives a class two options (Sovereign of Storms,
-- Dragon of Time), the first option row wins.
--
-- An item already wearing the exact enhancement the shop would apply
-- is skipped, so rerunning the script does not spend gold again. The
-- reply is waited on and the worn enhancement re-read before success
-- is logged. On the host the packet is injected, so the game window
-- may not redraw the enhancement until the inventory refreshes.

local IS_MAIN = bot.isMain()

local M = {}

local Presets = require("lib.class-presets")

local LABEL = "AutoEnchant"

local FORGE_MAP = "forge"

-- Forge specials: unlock quest id (nil for none) and the shop row
-- name fragment that identifies the enhancement, the way Skua picks
-- rows. Hearty also needs a faction rank.
local WEAPON_SPECIALS = {
    ["Forge Weapon Enhancement"] = { quest = 8738, shop = 2142, match = "forge" },
    ["Lacerate"] = { quest = 8739, shop = 2142, match = "lacerate" },
    ["Smite"] = { quest = 8740, shop = 2142, match = "smite" },
    ["Hero's Valiance"] = { quest = 8741, shop = 2142, match = "valiance" },
    ["Arcana's Concerto"] = { quest = 8742, shop = 2142, match = "concerto" },
    ["Acheron"] = { quest = 8820, shop = 2142, match = "acheron" },
    ["Elysium"] = { quest = 8821, shop = 2142, match = "elysium" },
    ["Praxis"] = { quest = 9171, shop = 2142, match = "praxis" },
    ["Dauntless"] = { quest = 9172, shop = 2142, match = "dauntless" },
    ["Ravenous"] = { quest = 9560, shop = 2142, match = "ravenous" },
}

local CAPE_SPECIALS = {
    ["Forge Cape Enhancement"] = { quest = 8758, shop = 2143, match = "forge" },
    ["Absolution"] = { quest = 8743, shop = 2143, match = "absolution" },
    ["Vainglory"] = { quest = 8744, shop = 2143, match = "vainglory" },
    ["Avarice"] = { quest = 8745, shop = 2143, match = "avarice" },
    ["Penitence"] = { quest = 8822, shop = 2143, match = "penitence" },
    ["Lament"] = { quest = 8823, shop = 2143, match = "lament" },
}

local HELM_SPECIALS = {
    ["Forge Helm Enhancement"] = { quest = 8828, shop = 2164, match = "forge" },
    ["Vim"] = { quest = 8824, shop = 2164, match = "vim" },
    ["Examen"] = { quest = 8825, shop = 2164, match = "examen" },
    ["Anima"] = { quest = 8826, shop = 2164, match = "anima" },
    ["Pneuma"] = { quest = 8827, shop = 2164, match = "pneuma" },
    ["Hearty"] = {
        quest = 9466, shop = 2164, match = "hearty",
        faction = "Grimskull Trolling", rank = 7,
    },
}

local SPECIALS = {
    weapon = WEAPON_SPECIALS,
    helm = HELM_SPECIALS,
    cape = CAPE_SPECIALS,
}

-- Sheet value to this script's special name, where they differ.
local SHEET_SPECIAL_NAMES = {
    weapon = { Valiance = "Hero's Valiance", Forge = "Forge Weapon Enhancement" },
    helm = { Forge = "Forge Helm Enhancement" },
    cape = { Forge = "Forge Cape Enhancement" },
}

-- Awe weapon specials by sheet name: the shop row fragment, in the
-- Awe shop for the class's base type. All need quest 2937 (Skua's
-- uAwe) completed.
local AWE_WEAPON_SPECIALS = {
    ["Awe Blast"] = "aweblast",
    ["Health Vamp"] = "healthvamp",
    ["Mana Vamp"] = "manavamp",
    ["Spiral Carve"] = "spiralcarve",
    ["Powerword Die"] = "powerworddie",
}

local AWE_UNLOCK_QUEST = 2937

-- Classic enhancement shops by base type: { below level 50, level 50+ }.
local BASE_SHOPS = {
    Fighter = { 141, 768 },
    Thief = { 142, 767 },
    Hybrid = { 143, 766 },
    Wizard = { 144, 765 },
    Healer = { 145, 762 },
    SpellBreaker = { 146, 764 },
    Lucky = { 147, 763 },
}

-- Awe weapon shops by base type (Wizard and SpellBreaker share one).
local AWE_WEAPON_SHOPS = {
    Fighter = 635,
    Thief = 637,
    Hybrid = 633,
    Wizard = 636,
    SpellBreaker = 636,
    Healer = 638,
    Lucky = 639,
}

local SLOT_WORD = {
    weapon = "weapon",
    helm = "helm",
    cape = "cape",
    class = "armor",
}

local EQUIP_SLOTS = {
    weapon = { "Weapon" },
    helm = { "he", "Helm" },
    cape = { "co", "Cape" },
    class = { "ar", "Class" },
}

local SLOT_KIND = {
    helm = "Helm",
    cape = "Cape",
    class = "Class",
}

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function selectValue(label)
    return input(label, "None")
end

local function norm(text)
    return tostring(text or ""):gsub("[%s']", ""):lower()
end

local function log(...)
    print(LABEL .. ": " .. table.concat({ ... }, " "))
end

local function safeOpen(shop)
    local ok, err = pcall(function() shop:open() end)
    if not ok then
        log("shop", tostring(shop.id), "did not open:", tostring(err))
        return nil
    end
    return shop:info()
end

local function rowName(row)
    local bag = engine.inventory.items[row.item_id]
    if bag and bag.name and bag.name ~= "" then return bag.name end
    return "item " .. tostring(row.item_id)
end

-- The equipped row for a slot, re-read live so checks after a send see
-- the enhancement the reply landed. Falls back to matching the bag
-- row's kind when the slot code differs.
local function equippedRow(slot)
    local equipped = engine.inventory.equipped
    for _, code in ipairs(EQUIP_SLOTS[slot]) do
        if equipped[code] then return equipped[code] end
    end
    local kind = SLOT_KIND[slot]
    if kind then
        for _, row in pairs(equipped) do
            local bag = engine.inventory.items[row.item_id]
            if bag and bag.kind == kind then return row end
        end
    end
    return nil
end

-- Resolves a slot's target: the named bag item when the input names
-- one, else the equipped item. Answers the row and how to re-read it.
local function resolveTarget(slot, named)
    if named and named ~= "Auto" then
        local row = engine.inventory.lookup(named, "bag")
        if not row then
            return nil, named .. " is not in the bag"
        end
        return row, "bag"
    end
    local row = equippedRow(slot)
    if not row then
        return nil, "nothing equipped for " .. slot
    end
    return row, "equipped"
end

local function unlocked(special)
    if special.quest and not bot.quest(special.quest).isCompleted() then
        return false, "quest " .. tostring(special.quest) .. " not completed"
    end
    if special.faction then
        local standing = bot.faction(special.faction)
        if standing.rank < special.rank then
            return false, special.faction .. " rank " .. tostring(special.rank)
                .. " needed (at " .. tostring(standing.rank) .. ")"
        end
    end
    return true
end

-- The best row for a slot word in an opened shop: highest level the
-- account can wear, upgrade rows only for members, like Skua. Level
-- nil rows rank below any level.
local function bestBasicRow(shopInfo, slotWord)
    local level = bot.player.level or 1
    local member = bot.player.upgraded and true or false
    local best
    for _, row in ipairs(shopInfo.items) do
        if norm(row.name):find(slotWord, 1, true) then
            local rowLevel = row.level or 0
            if rowLevel <= level and (member or not row.upgrade) then
                if not best
                    or rowLevel > (best.level or 0)
                    or (rowLevel == (best.level or 0) and row.upgrade and not best.upgrade)
                    or (rowLevel == (best.level or 0) and row.upgrade == best.upgrade
                        and row.cost < best.cost) then
                    best = row
                end
            end
        end
    end
    return best
end

local function specialRow(shopInfo, match)
    for _, row in ipairs(shopInfo.items) do
        if norm(row.name):find(match, 1, true) then return row end
    end
    return nil
end

local function alreadyWearing(row, enhRow)
    if not row.enh_id or row.enh_id ~= enhRow.item_id then return false end
    if enhRow.level == nil then return true end
    return row.enh_level == enhRow.level
end

-- Sends one enhancement and waits for the reply, then re-reads the
-- target to confirm the server landed it.
local function applyEnhancement(slot, target, source, shopId, enhRow)
    local name = rowName(target)
    if alreadyWearing(target, enhRow) then
        log(name, "already wears", enhRow.name, "; skipped")
        return true
    end
    local gold = bot.player.gold
    if gold ~= nil and gold < enhRow.cost then
        log("not enough gold for", enhRow.name, "on", name,
            "(have", tostring(gold), "need", tostring(enhRow.cost), ")")
        return false
    end
    local after = bot.packetSeq()
    engine.send("enhanceItemShop", target.item_id, enhRow.item_id, shopId)
    local packet, why = bot.packet("enhanceItemShop", 15000, after)
    if not packet then
        log("enhanceItemShop for", name, "was not answered:", tostring(why))
        return false
    end
    local fresh
    if source == "bag" then
        fresh = engine.inventory.items[target.item_id]
    else
        fresh = equippedRow(slot)
    end
    if not fresh or fresh.enh_id ~= enhRow.item_id then
        log("enhancement for", name, "did not land (still wearing",
            tostring(fresh and fresh.enh_id), ")")
        return false
    end
    log("enhanced", name, "with", enhRow.name,
        "(level", tostring(enhRow.level or "?") .. ")")
    engine.wait(250)
    return true
end

-- Enhances one slot from its plan: a forge special, an Awe weapon
-- special, or a base type. A nil plan means nothing was requested
-- for the slot. Answers true when the slot needed nothing, landed,
-- or was skipped as already wearing the enhancement.
local function enhanceSlot(slot, named, plan)
    if not plan then return true end
    if plan.kind == "invalid" then
        log(slot, "unknown enhancement:", tostring(plan.label))
        return false
    end

    local target, source = resolveTarget(slot, named)
    if not target then
        log(slot, "skipped:", tostring(source))
        return false
    end

    if plan.kind == "special" then
        local open, why = unlocked(plan.entry)
        if not open then
            log(plan.label, "is locked (", tostring(why), ");")
            log("unlock it with Unlock Forge Enchantments first")
            return false
        end
        local info = safeOpen(bot.shop(plan.entry.shop, FORGE_MAP))
        if not info then return false end
        local enhRow = specialRow(info, plan.entry.match)
        if not enhRow then
            log("no", plan.label, "row in forge shop", tostring(plan.entry.shop))
            return false
        end
        return applyEnhancement(slot, target, source, plan.entry.shop, enhRow)
    end

    if plan.kind == "awe" then
        if not bot.quest(AWE_UNLOCK_QUEST).isCompleted() then
            log(plan.label, "needs the Awe unlock (quest",
                tostring(AWE_UNLOCK_QUEST), "not completed)")
            return false
        end
        local shopId = AWE_WEAPON_SHOPS[plan.base]
        if not shopId then
            log(slot, "no Awe weapon shop for", tostring(plan.base))
            return false
        end
        -- Awe enhancement shops open from the current map, like
        -- Skua loads them.
        local info = safeOpen(bot.shop(shopId, engine.player.map))
        if not info then return false end
        local enhRow = specialRow(info, plan.match)
        if not enhRow then
            log("no", plan.label, "row in shop", tostring(shopId))
            return false
        end
        return applyEnhancement(slot, target, source, shopId, enhRow)
    end

    -- kind == "base"
    local shopId
    if slot == "weapon" and plan.awe then
        shopId = AWE_WEAPON_SHOPS[plan.base]
    else
        local pair = BASE_SHOPS[plan.base]
        shopId = pair and pair[(bot.player.level or 1) >= 50 and 2 or 1]
    end
    if not shopId then
        log(slot, "no", tostring(plan.base), "shop")
        return false
    end
    -- Classic enhancement shops open from the current map, the way
    -- Skua loads them.
    local info = safeOpen(bot.shop(shopId, engine.player.map))
    if not info then return false end
    local enhRow = bestBasicRow(info, SLOT_WORD[slot])
    if not enhRow then
        log("no", plan.base, SLOT_WORD[slot], "enhancement in shop",
            tostring(shopId), "for this level")
        return false
    end
    return applyEnhancement(slot, target, source, shopId, enhRow)
end

-- The plan for one slot from the manual selects.
local function manualPlan(slot, selection, baseType, aweWeapon)
    if selection ~= "None" then
        local entry = SPECIALS[slot] and SPECIALS[slot][selection]
        if not entry then return { kind = "invalid", label = selection } end
        return { kind = "special", entry = entry, label = selection }
    end
    if baseType then
        return { kind = "base", base = baseType, awe = aweWeapon and slot == "weapon" }
    end
    return nil
end

local function mapBase(value)
    if value == "Luck" then return "Lucky" end
    return value
end

local function basePlan(value)
    local base = mapBase(value)
    if base and BASE_SHOPS[base] then return { kind = "base", base = base } end
    return nil
end

-- The plan for one slot from a sheet row's values for that slot: the
-- first usable preference wins (an unlocked forge special, an Awe
-- special when Awe is unlocked, or a plain base stat).
local function presetPlan(slot, values, rowBase)
    local names = SHEET_SPECIAL_NAMES[slot] or {}
    for _, value in ipairs(values or {}) do
        local aweMatch = slot == "weapon" and AWE_WEAPON_SPECIALS[value]
        if aweMatch then
            if bot.quest(AWE_UNLOCK_QUEST).isCompleted() then
                return {
                    kind = "awe", match = aweMatch,
                    base = mapBase(rowBase), label = value,
                }
            end
        else
            local entry = SPECIALS[slot] and SPECIALS[slot][names[value] or value]
            if entry and unlocked(entry) then
                return { kind = "special", entry = entry, label = value }
            end
            local plan = basePlan(value)
            if plan then return plan end
        end
    end
    return nil
end

local function normClass(text)
    if not text then return nil end
    local trimmed = tostring(text):lower():match("^%s*(.-)%s*$")
    return (trimmed:gsub("%s+", " "))
end

local function presetFor(name)
    local key = normClass(name)
    if not key or key == "" then return nil end
    return Presets.byClass[key]
end

local function equippedClassName()
    local row = equippedRow("class")
    if row then
        local bag = engine.inventory.items[row.item_id]
        if bag and bag.name and bag.name ~= "" then return bag.name end
    end
    return bot.player.class
end

M.presetFor = presetFor

function M.main()
    local presetMode = selectValue("Class Preset")
    if presetMode ~= "Off" then
        local className = presetMode == "Custom"
            and input("Class Preset", "Auto") or equippedClassName()
        local preset = presetFor(className)
        if not preset then
            log("no preset for class:", tostring(className))
            return false
        end
        log("preset for", tostring(className), "(base", preset.base .. ")")
        local ok = true
        ok = enhanceSlot("weapon", input("Weapon Item", "Auto"),
            presetPlan("weapon", preset.weapon, preset.base)) and ok
        ok = enhanceSlot("helm", input("Helm Item", "Auto"),
            presetPlan("helm", preset.helm, preset.base)) and ok
        ok = enhanceSlot("cape", input("Cape Item", "Auto"),
            presetPlan("cape", preset.cape, preset.base)) and ok
        ok = enhanceSlot("class", input("Class Item", "Auto"),
            basePlan(preset.base)) and ok
        return ok
    end

    local weaponSel = selectValue("Weapon Enhancement")
    local capeSel = selectValue("Cape Enhancement")
    local helmSel = selectValue("Helm Enhancement")
    local baseSel = selectValue("Base Enhancement")
    local baseType = baseSel ~= "None" and baseSel or nil
    local aweWeapon = selectValue("Awe Weapon") == "Yes"

    local classNamed = input("Class Item", "Auto")
    local anyClass = classNamed ~= "Auto" or baseType ~= nil
    if weaponSel == "None" and capeSel == "None" and helmSel == "None"
        and not anyClass then
        log("everything set to None, nothing to do")
        return false
    end

    local ok = true
    ok = enhanceSlot("weapon", input("Weapon Item", "Auto"),
        manualPlan("weapon", weaponSel, baseType, aweWeapon)) and ok
    ok = enhanceSlot("helm", input("Helm Item", "Auto"),
        manualPlan("helm", helmSel, baseType, false)) and ok
    ok = enhanceSlot("cape", input("Cape Item", "Auto"),
        manualPlan("cape", capeSel, baseType, false)) and ok
    if anyClass then
        if not baseType then
            log("class skipped: set a Base Enhancement to enhance the class armor")
            ok = false
        else
            ok = enhanceSlot("class", classNamed,
                { kind = "base", base = baseType }) and ok
        end
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
