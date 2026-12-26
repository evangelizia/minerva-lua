--- name: Blinding Light of Destiny
--- keywords: blinding light of destiny, blod, blinding, light, destiny, spirit orb, loyal spirit orb, bright aura, brilliant aura, blinding aura, weapon kit, finding fragments, soul searching, mine crafting
--- select[Method]: Optimized, Fewest Dailies, Fewest Hours

-- Blinding Light of Destiny, ported from Good/BLoD/CoreBLOD.cs
-- (BlindingLightOfDestiny) and 0TheBlindingLightofDestiny.cs:
-- unlock mine-crafting, build the method's Blinding weapons in
-- the Light Merge shop (422, necropolis), farm the finale auras
-- (Brilliant x75, Bright x125, Loyal x250, Spirit Orb x500,
-- Blinding x1, one Ultimate Weapon Kit), turn in quest 2180 for
-- the shop token, buy the axe at shop 1415, and bank the token.
-- Methods: Fewest Dailies builds just the Blade, Optimized
-- (default) the Daggers and Mace, Fewest Hours the Mace, Bow and
-- Blade. Weapon and aura merge costs cross-checked on the wiki's
-- Light Merge page (tools/aqw-wiki); metal per weapon: Blade
-- Barium, Broadsword Gold, Daggers Aluminum, Bow Silver, Mace
-- Copper, Scythe Iron.
--
-- Aura farming follows Skua's shortcut order: Finding Fragments
-- turn-ins (quests 2174-2179, 10 fragments a turn-in out of
-- battleunderb) once quest 2163 is completed and a Blinding
-- weapon (or the token) is owned, then Ultimate Weapon Kit
-- Construction (2163) turn-ins paying Loyal/Bright directly, then
-- the plain merges (Loyal = 100 Spirit Orbs, Bright = 50 Loyal,
-- Brilliant = 25 Bright). Blinding Aura has no merge row, so
-- Fragments are the only source. The first weapon bootstraps
-- without shortcuts (Daggers is the cheap opener: Basic Weapon
-- Kit + Aluminum + 50 orbs).
--
-- Spirit Orbs come from the 2082/2083 turn-in loop
-- (lib.minecrafting.farmSpiritOrbs) instead of Skua's
-- SoulSearching boss loop (quest 939), the way the ArchPaladin
-- and Pink Blade ports already farm them; up to the 65000 cap
-- Skua puts on a single farm call. Metal pieces are daily-bound
-- (Mine Crafting, one metal a day each): when a day's metal is
-- spent the run stops capped and rerunning tomorrow resumes from
-- the bag and bank.
--
-- Not ported, matching the other ports: Skua's
-- EquipClass(Farm/Solo) swaps (fights use the equipped class, so
-- bring a solo-capable one for the kit bosses: Dai Tengu,
-- Greenguard Dragon, Chaos Sphinx, ProtoSartorium, Kitsune) and
-- its publicRoom pins (travel joins the configured room).
-- Kitsune is fought with the story module's boss rules published.
--
-- M.getBLoD(opts) is exported; opts.method is "Optimized"
-- (default), "Fewest Dailies" or "Fewest Hours". M.getSanctified
-- continues to the Sanctified Light of Destiny (quest 8112).

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local MineCrafting = require("lib.minecrafting")

local BLOD_AXE = "Blinding Light of Destiny"
local TOKEN_ID = 40187
local TOKEN_NAME = "Get Your Blinding Light of Destiny"
local LIGHT_SHOP = 422
local LIGHT_MAP = "necropolis"
local FORGE_SHOP = 434
local FORGE_MAP = "dwarfhold"
local FINAL_SHOP = 1415

local WEAPONS = {
    Bow = { metal = "Silver", fragmentQuest = 2174 },
    Daggers = { metal = "Aluminum", fragmentQuest = 2175 },
    Mace = { metal = "Copper", fragmentQuest = 2176 },
    Scythe = { metal = "Iron", fragmentQuest = 2177 },
    Broadsword = { metal = "Gold", fragmentQuest = 2178 },
    Blade = { metal = "Barium", fragmentQuest = 2179 },
}

local METHODS = {
    ["Fewest Dailies"] = { "Blade" },
    Optimized = { "Daggers", "Mace" },
    ["Fewest Hours"] = { "Mace", "Bow", "Blade" },
}

-- Base weapon merges past the Basic Weapon Kit and the metal.
local BASE_REQS = {
    Blade = { spiritOrb = 15, loyal = 1, brilliant = 1 },
    Broadsword = { spiritOrb = 20, loyal = 1, brilliant = 1 },
    Daggers = { spiritOrb = 50 },
    Bow = { undeadEnergy = 17, spiritOrb = 13, loyal = 1, brilliant = 1 },
    Mace = { undeadEnergy = 7, spiritOrb = 20, loyal = 1 },
    Scythe = { undeadEnergy = 10, spiritOrb = 10, loyal = 2 },
}

-- Bright weapon merges past the base weapon and Advanced Weapon Kit.
local BRIGHT_REQS = {
    Blade = { brilliant = 1 },
    Broadsword = { bright = 1, undeadEnergy = 25 },
    Daggers = { undeadEnergy = 50, spiritOrb = 75 },
    Bow = { loyal = 3 },
    Mace = { bright = 2 },
    Scythe = { brilliant = 2 },
}

local METALS = {
    Aluminum = { full = "Almighty Aluminum of Destiny",
        upgradeQuest = 2103, forgeQuest = 2129 },
    Barium = { full = "Blessed Barium of Destiny",
        upgradeQuest = 2104, forgeQuest = 2130 },
    Gold = { full = "Glorious Gold of Destiny",
        upgradeQuest = 2105, forgeQuest = 2131 },
    Iron = { full = "Immortal Iron of Destiny",
        upgradeQuest = 2106, forgeQuest = 2132 },
    Copper = { full = "Celestial Copper of Destiny",
        upgradeQuest = 2107, forgeQuest = 2133 },
    Silver = { full = "Sanctified Silver of Destiny",
        upgradeQuest = 2108, forgeQuest = 2134 },
    Platinum = { full = "Pious Platinum of Destiny",
        upgradeQuest = 2109, forgeQuest = 2135 },
}

local spiritOrb, loyalSpiritOrb, brightAura, brilliantAura, blindingAura
local findingFragments, farmFindingFrag, farmUltimateWK
local basicWK, advancedWK, ultimateWK
local upgradeMetal
local getBaseWeapon, getBrightWeapon, getBlindingWeapon

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function have(item, qty)
    return bot.inventory.count(item) >= (qty or 1)
end

-- isUnlocked reads the loaded quest definition, so load it
-- first; an unloaded quest reads as locked and would send the
-- unlock branches below after quests that are already done.
local function questUnlocked(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return false end
    return q.isUnlocked()
end

local function runSteps(steps)
    for _, step in ipairs(steps) do
        local ok, err, capped = step()
        if not ok then return false, err, capped end
    end
    return true
end

local function huntStep(step)
    if step.cell then
        local ok, err = Shared.huntInCell(step.map, step.cell,
            step.pad or "Left", step.monster, step.item, step.qty or 1,
            { timeout = false })
        if not ok then return false, err end
        return true
    end
    local ok, err = Shared.huntMonster(step.map, step.monster, step.item,
        step.qty or 1, { timeout = false })
    if not ok then return false, err end
    return true
end

local function huntSteps(steps)
    local fns = {}
    for _, step in ipairs(steps) do
        fns[#fns + 1] = function() return huntStep(step) end
    end
    return fns
end

local function battleUnderB(item, qty)
    if have(item, qty) then return true end
    if item == "Undead Energy" then
        local ok, err = MineCrafting.unlock()
        if not ok then return false, err end
    end
    bot.drop.add(item)
    print("BlindingLightOfDestiny: farming " .. item .. " in battleunderb ("
        .. bot.inventory.count(item) .. "/" .. qty .. ")")
    local ok, err = Shared.huntInCell("battleunderb", "Enter", "Spawn", nil,
        item, qty, { timeout = false })
    if not ok then return false, err end
    return true
end

local function lightMerge(item, qty)
    return Shared.buyAndWait(LIGHT_SHOP, LIGHT_MAP, item, qty)
end

-- Shop 1415 is a Book of Lore menu shop, not a place: the wiki lists
-- the Book of Lore under the toolbar button (plus Newbie/Stryche/
-- Wedding), and there is no /join bookoflore map to travel to --
-- travelling there just times out every attempt. Like Skua's
-- BuyItem(Bot.Map.Name, 1415, ...), buy from the current map.
local function finalShopBuy(item)
    return Shared.buyAndWait(FINAL_SHOP, bot.player.map, item)
end

local function cycleQuest(questId, reward, quant, choice, harvest)
    return Shared.cycleQuest(questId, reward, quant, choice, harvest)
end

-- Finding Fragments (quests 2174-2179): 10 fragments a turn-in,
-- the aura is the reward choice. Two server checks hide behind the
-- tracker: the quest chain slot must be unlocked (2163 completed,
-- gated in farmFindingFrag below; a bypassed accept turn-ins answer
-- "Missing Quest Progress"), and the raw quest data lists the
-- Blinding weapon itself as a required item (2174 reqd: Blinding Bow
-- of Destiny x1) that must be in the bag at turn-in, or the server
-- answers "Missing Required Item" at 10/10 fragments. Fragments
-- drop permanent (raw oItems bTemp:false, live-verified). Skua sells
-- held fragments first (a stale stack can stick the quest counter)
-- and calls GetBlindingWeapon before farming, which buys the weapon
-- from the final shop when only the token is owned; both steps are
-- mirrored here, verified instead of best-effort.
local FRAGMENTS = "Blinding Light Fragments"

local function permanentFragments()
    return bot.inventory.count(FRAGMENTS)
        - bot.inventory.count(FRAGMENTS, { temp = true })
end

local function sellHeldFragments()
    local _, withdrawErr = Shared.withdrawBank(FRAGMENTS)
    if withdrawErr then return false, withdrawErr end
    if permanentFragments() <= 0 then return true end
    local opened, openErr = pcall(function()
        bot.shop(276, "doomwood"):open()
    end)
    if not opened then
        return false, "could not open shop 276 to sell held "
            .. FRAGMENTS .. ": " .. tostring(openErr)
    end
    while permanentFragments() > 0 do
        local before = permanentFragments()
        local called, sold, err = pcall(bot.inventory.sell, FRAGMENTS, before)
        if not called then
            return false, "could not sell held " .. FRAGMENTS
                .. ": " .. tostring(sold)
        end
        if not sold then
            return false, "could not sell held " .. FRAGMENTS
                .. ": " .. tostring(err)
        end
        local spent = 0
        while permanentFragments() >= before and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        if permanentFragments() >= before then
            return false, "held " .. FRAGMENTS .. " did not sell ("
                .. before .. " permanent left); a stale stack breaks "
                .. "fragment turn-ins, so sell them manually and rerun"
        end
    end
    return true
end

-- The quest reqd weapon must be in hand: bagged, banked (drawn in),
-- or equipped (harvestFragments moves it to the bag for the turn-in).
-- A token-only owner gets the weapon bought from the final shop,
-- the way getBlindingWeapon's token path below does.
local function ensureFragmentWeapon(weaponName)
    if have(weaponName) then return true end
    if Shared.ensureBag(weaponName, 1) then return true end
    if bot.inventory.count(weaponName, "equipped") > 0 then return true end
    if bot.inventory.owns(TOKEN_ID) then
        if not Shared.ensureBag(TOKEN_ID, 1) then
            return false, weaponName .. " required in hand for Finding "
                .. "Fragments, and the shop token could not be drawn "
                .. "from the bank"
        end
        local ok, err = finalShopBuy(weaponName)
        if not ok then return false, err end
        pcall(function() bot.inventory.bankDeposit(TOKEN_ID) end)
        if have(weaponName) then return true end
        return false, weaponName .. " did not arrive after buying it "
            .. "with the shop token"
    end
    return false, weaponName .. " required in hand for Finding "
        .. "Fragments (quest reqd item); build or buy it, or move it "
        .. "to the bag from equipped, bank or house storage, then rerun"
end

local function equipFragmentWeapon(weaponName)
    -- The client refuses equips inside its 1.5s equip cooldown and
    -- while the world is briefly absent after a travel, so one send
    -- is not enough: retry on that spacing until it lands or the
    -- budget runs out, then say where the weapon actually is.
    local lastErr = nil
    local spent = 0
    while spent < 15000 do
        if bot.inventory.count(weaponName, "equipped") > 0 then return true end
        if bot.inventory.count(weaponName) < 1 then
            Shared.ensureBag(weaponName, 1)
        end
        if bot.inventory.count(weaponName) >= 1 then
            local called, ok, err = pcall(bot.inventory.equip, weaponName)
            if not called then
                lastErr = tostring(ok)
            elseif not ok then
                lastErr = tostring(err)
            end
        end
        spent = spent + bot.wait(1600)
    end
    if bot.inventory.count(weaponName, "equipped") > 0 then return true end
    return false, "could not equip " .. weaponName
        .. " for the fragment hunt (bag " .. bot.inventory.count(weaponName)
        .. ", bank " .. bot.inventory.count(weaponName, "bank")
        .. ", equipped " .. bot.inventory.count(weaponName, "equipped")
        .. (lastErr and "; last equip: " .. lastErr or "") .. ")"
end

local function bagFragmentWeapon(weaponName)
    -- Same client cooldown as equipping, on the unequip lock: retry
    -- on that spacing instead of failing the turn-in on one refusal.
    local lastErr = nil
    local spent = 0
    while spent < 15000 do
        if have(weaponName) then return true end
        if bot.inventory.count(weaponName, "equipped") <= 0 then
            return false, weaponName .. " is in neither the bag nor "
                .. "equipped (bank " .. bot.inventory.count(weaponName, "bank")
                .. "); it must be in the bag to turn in the fragment "
                .. "quest (reqd item)"
        end
        local called, ok, err = pcall(bot.inventory.unequip, "Weapon")
        if not called then
            lastErr = tostring(ok)
        elseif not ok then
            lastErr = tostring(err)
        end
        spent = spent + bot.wait(1600)
    end
    if have(weaponName) then return true end
    return false, weaponName .. " must be in the bag to turn in the "
        .. "fragment quest (reqd item); unequip it and rerun"
        .. (lastErr and "; last unequip: " .. lastErr or "")
end

local function restoreWeapon(itemId)
    if not itemId then return end
    if bot.inventory.count(itemId, "equipped") > 0 then return end
    if bot.inventory.count(itemId) < 1 then return end
    pcall(bot.inventory.equip, itemId)
end

local function harvestFragments(weaponName, q)
    local equipped, equipErr = equipFragmentWeapon(weaponName)
    if not equipped then
        return false, equipErr
    end
    while permanentFragments() < 10 do
        local permBefore = permanentFragments()
        local target = bot.inventory.count(FRAGMENTS) + 10
        local ok, err = Shared.huntInCell("battleunderb", "Enter", "Spawn",
            nil, FRAGMENTS, target, { timeout = false, quest = q })
        if not ok then return false, err end
        if permanentFragments() <= permBefore then
            return false, FRAGMENTS .. " are landing as temporary items "
                .. "(permanent " .. permanentFragments() .. ", temporary "
                .. bot.inventory.count(FRAGMENTS, { temp = true })
                .. ") instead of permanent ones; sell any held fragments, "
                .. "abandon the accepted fragment quest if its temporary "
                .. "progress is stuck, and rerun"
        end
    end
    local bagged, bagErr = bagFragmentWeapon(weaponName)
    if not bagged then
        return false, bagErr
    end
    return true
end

function findingFragments(weapon, item, quant)
    if have(item, quant) then return true end
    local weaponName = "Blinding " .. weapon .. " of Destiny"
    local worn = engine.inventory.equipped["Weapon"]
    local wornItemId = worn and worn.item_id or nil
    local ensured, ensureErr = ensureFragmentWeapon(weaponName)
    if not ensured then return false, ensureErr end
    local sold, sellErr = sellHeldFragments()
    if not sold then return false, sellErr end
    bot.drop.add(FRAGMENTS)
    bot.drop.add(item)
    if item == "Spirit Orb" then
        bot.drop.add({ "Undead Essence", "Bone Dust" })
    end
    local questId = WEAPONS[weapon].fragmentQuest
    print("BlindingLightOfDestiny: finding fragments for " .. item
        .. " (" .. bot.inventory.count(item) .. "/" .. quant .. ")")
    local ok, err, capped = cycleQuest(questId, item, quant, item, function()
        return harvestFragments(weaponName, bot.quest(questId))
    end)
    restoreWeapon(wornItemId)
    return ok, err, capped
end

-- The fragment shortcut needs quest 2163 ever completed and the
-- matching Blinding weapon (or the shop token) owned, as in Skua;
-- findingFragments turns a token-only owner into a weapon owner by
-- buying the weapon from the final shop, since the turn-in needs
-- the weapon itself in the bag (its reqd item).
function farmFindingFrag(weapon, item, quant)
    if have(item, quant) then return true end
    if not Shared.chainCompleted(bot.quest(2163)) then return true end
    local weaponName = "Blinding " .. weapon .. " of Destiny"
    if not bot.inventory.owns(weaponName)
        and not bot.inventory.owns(TOKEN_ID) then
        return true
    end
    return findingFragments(weapon, item, quant)
end

function farmUltimateWK(item, quant)
    if have(item, quant) then return true end
    if not questUnlocked(2163) then return true end
    return ultimateWK(item, quant)
end

-- Weapon kits (quests 2136 / 2162 / 2163)

function basicWK(quant)
    quant = quant or 1
    if have("Basic Weapon Kit", quant) then return true end
    if not questUnlocked(2136) then
        print("BlindingLightOfDestiny: unlocking Basic Weapon Kit quest")
        local metal = "Aluminum"
        for _, name in ipairs({ "Aluminum", "Barium", "Gold", "Iron",
            "Copper", "Silver", "Platinum" }) do
            if bot.inventory.count(name) > 0
                or bot.inventory.count(name, "bank") > 0 then
                metal = name
                break
            end
        end
        local ok, err, capped = upgradeMetal(metal)
        if not ok then return false, err, capped end
    end
    bot.drop.add("Basic Weapon Kit")
    return cycleQuest(2136, "Basic Weapon Kit", quant, "Basic Weapon Kit",
        function()
            local ok, err, capped = runSteps(huntSteps({
                { map = "forest", cell = "Forest3", pad = "Left",
                    item = "Zardman's StoneHammer", qty = 1 },
                { map = "noobshire", cell = "North", pad = "Left",
                    monster = "Horc Noob", item = "Noob Blade Oil", qty = 1 },
                { map = "farm", cell = "Crop1", pad = "Right",
                    monster = "Scarecrow", item = "Burlap Cloth", qty = 4 },
            }))
            if not ok then return false, err, capped end
            if not questUnlocked(4614) then
                Shared.updateChain(4614)
            end
            return runSteps(huntSteps({
                { map = "pyramid", monster = "Mummy",
                    item = "Triple Ply Mummy Wrap", qty = 7 },
                { map = "pyramid", monster = "Golden Scarab",
                    item = "Golden Lacquer Finish", qty = 1 },
                { map = "lair", monster = "Bronze Draconian",
                    item = "Bronze Brush", qty = 1 },
                { map = "bloodtusk", monster = "Rock",
                    item = "Rocky Stone Sharpener", qty = 1 },
            }))
        end)
end

function advancedWK(quant)
    quant = quant or 1
    if have("Advanced Weapon Kit", quant) then return true end
    if not questUnlocked(2162) then
        print("BlindingLightOfDestiny: unlocking Advanced Weapon Kit quest")
        local ok, err, capped = basicWK(1)
        if not ok then return false, err, capped end
    end
    bot.drop.add("Advanced Weapon Kit")
    return cycleQuest(2162, "Advanced Weapon Kit", quant,
        "Advanced Weapon Kit", function()
            return runSteps(huntSteps({
                { map = "hachiko", monster = "Dai Tengu",
                    item = "Superior Blade Oil", qty = 1 },
                { map = "airstorm", monster = "Lightning Ball",
                    item = "Shining Lacquer Finish", qty = 1 },
                { map = "faerie", monster = "Cyclops Warlord",
                    item = "Brass Awl", qty = 1 },
                { map = "darkoviaforest", monster = "Lich of the Stone",
                    item = "Slate Stone Sharpener", qty = 1 },
                { map = "safiria", cell = "c3", pad = "Left",
                    monster = "Chaos Lycan", item = "WolfClaw Hammer", qty = 1 },
                { map = "lycan", cell = "r4", pad = "Left",
                    monster = "Chaos Vampire Knight", item = "Silver Brush",
                    qty = 1 },
                { map = "sandport", cell = "r3", pad = "Right",
                    monster = "Tomb Robber", item = "Leather Case", qty = 1 },
                { map = "pines", cell = "Path1", pad = "Left",
                    monster = "LeatherWing", item = "Leatherwing Hide",
                    qty = 10 },
            }))
        end)
end

-- One kit cycle, or one aura cycle when item names an aura reward
-- (FarmUltimateWK): quest 2163 pays the choice at turn-in.
function ultimateWK(item, quant)
    item = item or "Ultimate Weapon Kit"
    quant = quant or 1
    if have(item, quant) then return true end
    if not questUnlocked(2163) then
        print("BlindingLightOfDestiny: unlocking Ultimate Weapon Kit quest")
        local ok, err, capped = advancedWK(1)
        if not ok then return false, err, capped end
    end
    bot.drop.add(item)
    Shared.updateChain(999)
    return cycleQuest(2163, item, quant, item, function()
        local ok, err, capped = runSteps(huntSteps({
            { map = "dragonplane", cell = "r2", pad = "Right",
                monster = "Earth Elemental", item = "Great Ornate Warhammer",
                qty = 1 },
            { map = "greendragon", cell = "Boss", pad = "Left",
                monster = "Greenguard Dragon",
                item = "Greenguard Dragon Hide", qty = 3 },
            { map = "sandcastle", cell = "r7", pad = "Left",
                monster = "Chaos Sphinx", item = "Gold Brush", qty = 1 },
            { map = "crashsite", cell = "Boss", pad = "Left",
                monster = "ProtoSartorium",
                item = "Non-abrasive Power Powder", qty = 1 },
        }))
        if not ok then return false, err, capped end
        bot.combat.rules("Kitsune", "rules.kitsune")
        ok, err = huntStep({ map = "kitsune", cell = "Boss", pad = "Left",
            monster = "Kitsune", item = "No. 1337 Blade Oil", qty = 1 })
        if not ok then return false, err end
        return runSteps(huntSteps({
            { map = "citadel", cell = "m14", pad = "Left",
                monster = "Grand Inquisitor",
                item = "Blinding Lacquer Finish", qty = 1 },
            { map = "djinn", monster = "Harpy",
                item = "Suede Travel Case", qty = 1 },
            { map = "roc", cell = "Enter", pad = "Spawn",
                monster = "Rock Roc", item = "Sharp Stone Sharpener", qty = 1 },
        }))
    end)
end

-- Aura chain (Spirit Orb cap mirrors Skua's farm calls)

function spiritOrb(quant)
    quant = math.min(quant, 65000)
    if have("Spirit Orb", quant) then return true end
    local ok, err, capped = farmFindingFrag("Blade", "Spirit Orb", quant)
    if not ok then return false, err, capped end
    ok, err, capped = farmFindingFrag("Broadsword", "Spirit Orb", quant)
    if not ok then return false, err, capped end
    if have("Spirit Orb", quant) then return true end
    return MineCrafting.farmSpiritOrbs(quant)
end

local function mergeLoop(item, quant, ingredient)
    while not have(item, quant) do
        local ok, err, capped = ingredient()
        if not ok then return false, err, capped end
        ok, err = lightMerge(item, quant)
        if not ok then return false, err end
    end
    return true
end

local function fragThen(weapons, item, quant)
    for _, weapon in ipairs(weapons) do
        local ok, err, capped = farmFindingFrag(weapon, item, quant)
        if not ok then return false, err, capped end
        if have(item, quant) then return true end
    end
    return farmUltimateWK(item, quant)
end

function loyalSpiritOrb(quant)
    if have("Loyal Spirit Orb", quant) then return true end
    local ok, err, capped = fragThen({ "Blade", "Daggers", "Scythe" },
        "Loyal Spirit Orb", quant)
    if not ok then return false, err, capped end
    if have("Loyal Spirit Orb", quant) then return true end
    return mergeLoop("Loyal Spirit Orb", quant, function()
        return spiritOrb(100 * quant)
    end)
end

function brightAura(quant)
    if have("Bright Aura", quant) then return true end
    local ok, err, capped = fragThen({ "Bow", "Broadsword", "Scythe" },
        "Bright Aura", quant)
    if not ok then return false, err, capped end
    if have("Bright Aura", quant) then return true end
    return mergeLoop("Bright Aura", quant, function()
        return loyalSpiritOrb(50 * quant)
    end)
end

function brilliantAura(quant)
    if have("Brilliant Aura", quant) then return true end
    local ok, err, capped = fragThen({ "Mace" }, "Brilliant Aura", quant)
    if not ok then return false, err, capped end
    if have("Brilliant Aura", quant) then return true end
    return mergeLoop("Brilliant Aura", quant, function()
        return brightAura(25 * quant)
    end)
end

function blindingAura(quant)
    if have("Blinding Aura", quant) then return true end
    local ok, err, capped = farmFindingFrag("Scythe", "Blinding Aura", quant)
    if not ok then return false, err, capped end
    for _, weapon in ipairs({ "Blade", "Broadsword", "Daggers", "Bow", "Mace" }) do
        if have("Blinding Aura", quant) then return true end
        ok, err, capped = farmFindingFrag(weapon, "Blinding Aura", quant)
        if not ok then return false, err, capped end
    end
    if have("Blinding Aura", quant) then return true end
    return false, "Blinding Aura only comes from Finding Fragments "
        .. "(quest 2163 completed with a Blinding weapon owned)"
end

-- Metal upgrades (quests 2103-2109, forge keys 2129-2135)

function upgradeMetal(metalName)
    local spec = METALS[metalName]
    if not spec then return false, "unknown metal " .. tostring(metalName) end
    local partial = spec.full:match("^%S+%s+%S+")
    if not have(spec.full) then
        if not have(partial) then
            bot.drop.add(partial)
            local q, acceptErr = Shared.acceptQuest(spec.upgradeQuest)
            if not q then
                return false, "quest " .. spec.upgradeQuest
                    .. " did not accept: " .. tostring(acceptErr)
            end
            local ok, err, capped
            if not Shared.ensureBag(metalName, 1) then
                ok, err, capped = MineCrafting.ensure(metalName, 1)
                if not ok then return false, err, capped end
            end
            ok, err, capped = runSteps({
                function() return battleUnderB("Undead Energy", 25) end,
                function() return spiritOrb(5) end,
                function()
                    return huntStep({ map = "arcangrove",
                        monster = "Seed Spitter", item = "Paladaffodil",
                        qty = 25 })
                end,
            })
            if not ok then return false, err, capped end
            local before = bot.inventory.count(partial)
            local turned, turnErr = Shared.turnIn(q,
                { register_rewards = true })
            if not turned then
                return false, "quest " .. spec.upgradeQuest
                    .. " turn-in failed: " .. tostring(turnErr)
            end
            if not Shared.waitFor(partial, before + 1, { timeout = 5000 }) then
                return false, partial .. " did not arrive after quest "
                    .. spec.upgradeQuest .. " turn-in"
            end
        end
        local ok, err, capped = runSteps({
            function() return brightAura(2) end,
            function() return loyalSpiritOrb(5) end,
            function()
                return Shared.buyAndWait(FORGE_SHOP, FORGE_MAP, spec.full)
            end,
        })
        if not ok then return false, err, capped end
    end

    if not questUnlocked(2136) then
        print("BlindingLightOfDestiny: unlocking Basic Weapon Kit "
            .. "with the " .. spec.forgeQuest .. " forge key")
        bot.drop.add(spec.full)
        local q, acceptErr = Shared.acceptQuest(spec.forgeQuest,
            { skip_once = true })
        if not q then
            -- The forge key quest is one-time: already completed
            -- on an earlier run. That completion is what unlocks
            -- 2136, so recheck instead of stopping here.
            if questUnlocked(2136) then return true end
            return false, "quest " .. spec.forgeQuest .. " did not accept: "
                .. tostring(acceptErr)
        end
        local ok, err = huntStep({ map = "dwarfhold", cell = "Enter",
            pad = "Spawn", monster = "Albino Bat", item = "Forge Key",
            qty = 1 })
        if not ok then return false, err end
        local before = bot.inventory.count(spec.full)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest " .. spec.forgeQuest .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if not Shared.waitFor(spec.full, math.max(before, 1),
            { timeout = 5000 }) then
            return false, spec.full .. " did not arrive after quest "
                .. spec.forgeQuest .. " turn-in"
        end
    end
    return true
end

-- Weapons

local function farmAuraReqs(reqs)
    local steps = {}
    if reqs.undeadEnergy then
        local qty = reqs.undeadEnergy
        steps[#steps + 1] = function()
            return battleUnderB("Undead Energy", qty)
        end
    end
    if reqs.spiritOrb then
        local qty = reqs.spiritOrb
        steps[#steps + 1] = function() return spiritOrb(qty) end
    end
    if reqs.loyal then
        local qty = reqs.loyal
        steps[#steps + 1] = function() return loyalSpiritOrb(qty) end
    end
    if reqs.bright then
        local qty = reqs.bright
        steps[#steps + 1] = function() return brightAura(qty) end
    end
    if reqs.brilliant then
        local qty = reqs.brilliant
        steps[#steps + 1] = function() return brilliantAura(qty) end
    end
    return runSteps(steps)
end

function getBaseWeapon(weapon)
    local baseName = weapon .. " of Destiny"
    if have(baseName) then return true end
    return runSteps({
        function() return upgradeMetal(WEAPONS[weapon].metal) end,
        function() return basicWK(1) end,
        function() return farmAuraReqs(BASE_REQS[weapon]) end,
        function() return lightMerge(baseName) end,
    })
end

function getBrightWeapon(weapon)
    local brightName = "Bright " .. weapon .. " of Destiny"
    if have(brightName) then return true end
    return runSteps({
        function() return getBaseWeapon(weapon) end,
        function() return advancedWK(1) end,
        function() return farmAuraReqs(BRIGHT_REQS[weapon]) end,
        function() return lightMerge(brightName) end,
    })
end

function getBlindingWeapon(weapon)
    local blindingName = "Blinding " .. weapon .. " of Destiny"
    if have(blindingName) then return true end
    -- Past owners skip the farm: the token opens shop 1415, which
    -- sells every Blinding weapon outright.
    if bot.inventory.owns(TOKEN_ID) then
        local ok, err = Shared.ensureBag(TOKEN_ID, 1)
        if ok then
            ok, err = finalShopBuy(blindingName)
            if not ok then return false, err end
            pcall(function() bot.inventory.bankDeposit(TOKEN_ID) end)
            return true
        end
    end
    return runSteps({
        function() return getBrightWeapon(weapon) end,
        function() return ultimateWK() end,
        function() return lightMerge(blindingName) end,
    })
end

function M.getBLoD(opts)
    opts = opts or {}
    local method = opts.method or "Optimized"
    local weapons = METHODS[method] or METHODS.Optimized

    if bot.inventory.owns(BLOD_AXE) then
        print("BlindingLightOfDestiny: already owned")
        return true
    end

    local ok, err, capped = MineCrafting.unlock()
    if not ok then return false, err, capped end

    for _, weapon in ipairs(weapons) do
        print("BlindingLightOfDestiny: Blinding " .. weapon .. " of Destiny")
        ok, err, capped = getBlindingWeapon(weapon)
        if not ok then return false, err, capped end
    end

    print("BlindingLightOfDestiny: finale auras for quest 2180")
    ok, err, capped = runSteps({
        function() return brilliantAura(75) end,
        function() return brightAura(125) end,
        function() return loyalSpiritOrb(250) end,
        function() return spiritOrb(500) end,
        function() return blindingAura(1) end,
        function() return ultimateWK() end,
    })
    if not ok then return false, err, capped end

    ok, err = Class.runQuest(2180, {})
    if not ok then return false, err end

    if not Shared.ensureBag(TOKEN_ID, 1) then
        if not Shared.waitFor(TOKEN_ID, 1, { timeout = 5000 }) then
            return false, TOKEN_NAME .. " did not arrive after quest 2180"
        end
    end
    ok, err = finalShopBuy(BLOD_AXE)
    if not ok then return false, err end
    pcall(function() bot.inventory.bankDeposit(TOKEN_ID) end)
    print("BlindingLightOfDestiny: acquired")
    return true
end

function M.getSanctified(opts)
    if bot.inventory.owns("Sanctified Light of Destiny") then
        print("BlindingLightOfDestiny: Sanctified already owned")
        return true
    end
    local ok, err, capped = M.getBLoD({ method = "Fewest Hours" })
    if not ok then return false, err, capped end

    print("BlindingLightOfDestiny: Sanctified Light of Destiny (quest 8112)")
    ok, err, capped = runSteps({
        function() return upgradeMetal("Gold") end,
        function() return upgradeMetal("Platinum") end,
        function() return battleUnderB("Bone Dust", 300) end,
        function() return loyalSpiritOrb(25) end,
        function()
            return huntStep({ map = "Extinction", monster = "Cyworg",
                item = "Refined Metal", qty = 5 })
        end,
    })
    if not ok then return false, err, capped end

    ok, err = Class.runQuest(8112, {})
    if not ok then return false, err end
    print("BlindingLightOfDestiny: Sanctified acquired")
    return true
end

-- Single-weapon and aura steps, exported for scripts that need
-- one Blinding weapon or aura without the full finale (the
-- ArchMage Book of Magus wants the Mace and 200 Brilliant Aura).
M.getBlindingWeapon = getBlindingWeapon
M.brightAura = brightAura
M.brilliantAura = brilliantAura
M.loyalSpiritOrb = loyalSpiritOrb
M.blindingAura = blindingAura

M.acquire = M.getBLoD

function M.main()
    local ok, err, capped = M.getBLoD({
        method = input("Method", "Optimized"),
    })
    if not ok then
        print("BlindingLightOfDestiny: " .. tostring(err))
        print("BlindingLightOfDestiny: not acquired")
        return capped == true
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
