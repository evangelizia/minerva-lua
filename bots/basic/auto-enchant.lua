--- name: Auto Enchant
--- keywords: basic, enchant, enhance, forge enhancement, auto enhance, weapon enhancement, cape enhancement, helm enhancement, class preset
--- input[Class]: string, Auto
--- input[Weapon Enhancement]: string, Auto
--- input[Helm Enhancement]: string, Auto
--- input[Cape Enhancement]: string, Auto
--- input[Base Enhancement]: string, Auto

-- Applies enhancements with the enhanceItemShop packet, the same one
-- the game client sends from its enhancement shop UI and Skua's
-- CoreAdvanced.AutoEnhance sends: %xt%zm%enhanceItemShop%room%
-- <itemID>%<enhancementItemID>%<shopID>%. Grimlite has no sender for
-- it; its users enhance through the client UI.
--
-- Everything defaults to Auto: the sheet template for the equipped
-- class (lib/class-presets.lua, generated from the All Classes Forge
-- Enhancements sheet) applied to the equipped weapon, helm, cape and
-- class armor. Type over any input to override just that piece:
--
--   Class               a class name for another class's template,
--                       or None for no template
--   Weapon/Helm/Cape    an enhancement name (Dauntless, Vim, Lucky,
--                       Awe Blast, ...) or None to skip the slot
--   Base                the class armor's enhancement type
--
-- Sheet values are preferences in order: the first unlocked forge
-- special wins, Awe Blast/Health Vamp/Mana Vamp need the Awe unlock
-- (quest 2937), and a plain base stat (Luck/Wizard/Healer/Fighter)
-- means that type's classic enhancement. If no preference is usable,
-- the slot follows the class base stat with that classic enhancement
-- instead of being skipped; Luck-base classes try the plain Forge
-- enhancement for the slot before that base fallback, since Forge's
-- STR/INT/LUK distribution beats Lucky's spread for them (typed
-- bases such as Wizard/Fighter/Healer beat Forge on their main
-- stat, so they keep the base fallback directly). Forge specials
-- are gated
-- on their unlock quest (bots/enhancement/
-- 00-unlock-forge-enchantment farms those), and Hearty additionally
-- on Grimskull Trolling rank 7. Where the sheet gives a class two
-- options (Sovereign of Storms, Dragon of Time), the first wins.
--
-- An item already wearing the exact enhancement the shop would apply
-- is skipped, so rerunning the script does not spend gold again. The
-- reply is waited on and the worn enhancement re-read before success
-- is logged. On the host the packet is injected, so the game window
-- may not redraw the enhancement until the inventory refreshes. Shop
-- rows must carry their level and upgrade flag (current engine);
-- older builds stop in the base path instead of mis-picking a row.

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

-- Typed base values to their canonical type name.
local BASE_LOOKUP = {
    luck = "Lucky",
    lucky = "Lucky",
    wizard = "Wizard",
    healer = "Healer",
    fighter = "Fighter",
    thief = "Thief",
    hybrid = "Hybrid",
    spellbreaker = "SpellBreaker",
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
    -- Cape enhancements apply to the back slot (`ba`, the
    -- Enchanted Cape of Awe kind of item), not `co`, which holds
    -- a coat/armor piece the cape row cannot enhance.
    cape = { "ba", "Cape" },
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

local function norm(text)
    return tostring(text or ""):gsub("[%s']", ""):lower()
end

-- Typed names to special entries, by normalized name, including the
-- sheet names (Valiance, Forge) for the specials they map to.
local SPECIAL_LOOKUP = {}
for slot, specials in pairs(SPECIALS) do
    local lookup = {}
    for name in pairs(specials) do lookup[norm(name)] = name end
    for sheet, script in pairs(SHEET_SPECIAL_NAMES[slot] or {}) do
        lookup[norm(sheet)] = script
    end
    SPECIAL_LOOKUP[slot] = lookup
end

local AWE_LOOKUP = {}
for name, match in pairs(AWE_WEAPON_SPECIALS) do
    AWE_LOOKUP[norm(name)] = { match = match, label = name }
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

-- The best row matching a predicate in an opened shop: highest
-- level the account can wear, upgrade rows only for members, like
-- Skua. Shop rows arrive level-ascending, so first match alone
-- would pick the level 30 row of every enhancement.
local function bestRow(shopInfo, matches)
    local level = bot.player.level or 1
    local member = bot.player.upgraded and true or false
    local best
    for _, row in ipairs(shopInfo.items) do
        if matches(row) then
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

local function bestBasicRow(shopInfo, slotWord)
    return bestRow(shopInfo, function(row)
        return norm(row.name):find(slotWord, 1, true)
    end)
end

local function specialRow(shopInfo, match)
    return bestRow(shopInfo, function(row)
        return norm(row.name):find(match, 1, true)
    end)
end

local function logOldEngineRows()
    log("shop rows carry no level/upgrade fields (old engine);",
        "update Minerva to use Auto Enchant")
end

local function alreadyWearing(row, enhRow)
    if not row.enh_id or row.enh_id ~= enhRow.item_id then return false end
    if enhRow.level == nil then return true end
    return row.enh_level == enhRow.level
end

-- Sends one enhancement and waits for the reply, then re-reads the
-- target to confirm the server landed it.
local function applyEnhancement(slot, target, shopId, enhRow)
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
    local fresh = equippedRow(slot)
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
local function enhanceSlot(slot, plan)
    if not plan then return true end
    if plan.kind == "invalid" then
        log(slot, "unknown enhancement:", tostring(plan.label))
        return false
    end

    local target = equippedRow(slot)
    if not target then
        log(slot, "skipped: nothing equipped")
        return false
    end

    if plan.kind == "locked" then
        log(slot, plan.label, "is locked (", tostring(plan.reason), ");",
            slot, "skipped")
        log("unlock it with Unlock Forge Enchantments first")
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
        if enhRow.level == nil then
            logOldEngineRows()
            return false
        end
        return applyEnhancement(slot, target, plan.entry.shop, enhRow)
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
        if enhRow.level == nil then
            logOldEngineRows()
            return false
        end
        return applyEnhancement(slot, target, shopId, enhRow)
    end

    -- kind == "base"
    local pair = BASE_SHOPS[plan.base]
    local shopId = pair and pair[(bot.player.level or 1) >= 50 and 2 or 1]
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
    if enhRow.level == nil then
        -- Rows carry no level (or upgrade flag) on engines built
        -- before the shop-row fields landed: ranking them here
        -- picks the cheapest (level 1) row, and a non-member can
        -- be handed an upgrade row the server silently refuses.
        logOldEngineRows()
        return false
    end
    return applyEnhancement(slot, target, shopId, enhRow)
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
-- special when Awe is unlocked, or a plain base stat). When no
-- preference is usable, the slot follows the class base stat with
-- that classic enhancement (logging the locked or unknown first
-- preference it fell back from); the blocked plan is only returned
-- when the class base itself has no classic shop.
local function presetPlan(slot, values, rowBase)
    local names = SHEET_SPECIAL_NAMES[slot] or {}
    local blocked
    local function block(plan)
        if not blocked then blocked = plan end
    end
    for _, value in ipairs(values or {}) do
        local aweMatch = slot == "weapon" and AWE_WEAPON_SPECIALS[value]
        if aweMatch then
            if bot.quest(AWE_UNLOCK_QUEST).isCompleted() then
                return {
                    kind = "awe", match = aweMatch,
                    base = mapBase(rowBase), label = value,
                }
            end
            block({
                kind = "locked", label = value,
                reason = "Awe unlock quest " .. tostring(AWE_UNLOCK_QUEST)
                    .. " not completed",
            })
        else
            local entry = SPECIALS[slot] and SPECIALS[slot][names[value] or value]
            if entry then
                local open, why = unlocked(entry)
                if open then
                    return { kind = "special", entry = entry, label = value }
                end
                block({ kind = "locked", label = value, reason = why })
            end
            local plan = basePlan(value)
            if plan then return plan end
            if not entry then
                block({ kind = "invalid", label = value })
            end
        end
    end
    if blocked then
        -- Luck-base classes: plain Forge (STR/INT/LUK, no
        -- DEX/WIS/END) beats the Lucky spread on weapon/helm/cape
        -- when its early forge quest is done. Typed bases keep
        -- their stronger main stat through the base fallback below.
        if rowBase == "Luck" then
            local forgeName = names["Forge"]
            local forgeEntry = forgeName and SPECIALS[slot]
                and SPECIALS[slot][forgeName]
            if forgeEntry and unlocked(forgeEntry) then
                if blocked.kind == "invalid" then
                    log(slot, "unknown enhancement:", blocked.label,
                        "; following Forge enhancement")
                else
                    log(slot, blocked.label, "is locked (", blocked.reason,
                        "); following Forge enhancement")
                end
                return { kind = "special", entry = forgeEntry, label = "Forge" }
            end
        end
        local fallback = basePlan(rowBase)
        if fallback then
            if blocked.kind == "invalid" then
                log(slot, "unknown enhancement:", blocked.label,
                    "; following class enchantment", rowBase)
            else
                log(slot, blocked.label, "is locked (", blocked.reason,
                    "); following class enchantment", rowBase)
            end
            return fallback
        end
    end
    return blocked
end

-- The plan for a typed enhancement name: a forge special, an Awe
-- weapon special, a base type, None to skip, or invalid.
local function planForValue(slot, text)
    local word = tostring(text):lower():match("^%s*(.-)%s*$")
    if word == "" or word == "none" or word == "off" then return nil end
    if slot == "weapon" then
        local awe = AWE_LOOKUP[norm(text)]
        if awe then
            return { kind = "awe", match = awe.match, label = awe.label }
        end
    end
    local scriptName = SPECIAL_LOOKUP[slot] and SPECIAL_LOOKUP[slot][norm(text)]
    if scriptName then
        return {
            kind = "special", entry = SPECIALS[slot][scriptName],
            label = scriptName,
        }
    end
    local base = BASE_LOOKUP[norm(text)]
    if base then return { kind = "base", base = base } end
    return { kind = "invalid", label = text }
end

-- A slot's plan: the typed override when the input names one, else
-- the preset row's plan for the slot. A typed Awe special borrows
-- the preset's base type for its shop when it has none of its own.
local function slotPlan(slot, typed, preset)
    if typed ~= "Auto" then
        local plan = planForValue(slot, typed)
        if plan and plan.kind == "awe" and not plan.base and preset then
            plan.base = mapBase(preset.base)
        end
        return plan
    end
    if preset then return presetPlan(slot, preset[slot], preset.base) end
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
M.planForValue = planForValue

function M.main()
    local classText = input("Class", "Auto")
    local preset
    if classText ~= "None" and classText ~= "Off" then
        local className = classText ~= "Auto" and classText or equippedClassName()
        preset = presetFor(className)
        if preset then
            log("preset for", tostring(className), "(base", preset.base .. ")")
        else
            log("no preset for class:", tostring(className),
                "(typed enhancements still apply)")
        end
    end

    local weaponText = input("Weapon Enhancement", "Auto")
    local helmText = input("Helm Enhancement", "Auto")
    local capeText = input("Cape Enhancement", "Auto")
    local baseText = input("Base Enhancement", "Auto")
    if not preset and weaponText == "Auto" and helmText == "Auto"
        and capeText == "Auto" and baseText == "Auto" then
        log("no preset and no typed enhancements, nothing to do")
        return false
    end

    local ok = true
    ok = enhanceSlot("weapon", slotPlan("weapon", weaponText, preset)) and ok
    ok = enhanceSlot("helm", slotPlan("helm", helmText, preset)) and ok
    ok = enhanceSlot("cape", slotPlan("cape", capeText, preset)) and ok
    local classPlan
    if baseText ~= "Auto" then
        classPlan = planForValue("class", baseText)
    elseif preset then
        classPlan = basePlan(preset.base)
    end
    ok = enhanceSlot("class", classPlan) and ok
    return ok
end

if IS_MAIN then
    M.main()
end

return M
