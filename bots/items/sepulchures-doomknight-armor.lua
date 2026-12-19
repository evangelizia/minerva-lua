--- name: Sepulchure's DoomKnight Armor
--- keywords: sepulchure's doomknight armor, sdka, doomknight armor, doomknight, dark spirit orb, hard core metals, doom merge, pinpoint
--- select[Dark Spirit Orb Quest]: A Penny for Your Foughts, Dark Spirit Orbs

-- Sepulchure's DoomKnight Armor, ported from Evil/SDKA/CoreSDKA.cs:
-- unlock Hard Core Metals (quests 2069-2090), bank the day's
-- daily metal, build the Necrotic Daggers, Broadsword and Bow in
-- the Doom Merge (necropolis 423) through their Squire, Soldier
-- and Knight weapon-kit tiers, then the Summoning (2187) with
-- the pinpoint quests (2181/2183/2186) paying the auras. Merge
-- costs cross-checked on the wiki's Doom Merge (1) page; Dark
-- Spirit Orb sources on its item page (tools/aqw-wiki).
--
-- Members only, and daily-bound: Arsenic, Chromium and Rhodium
-- each come one per Hard Core Metals day, so a fresh account's
-- run stops capped at each metal gate and resumes tomorrow from
-- the bag and bank. Owning the armor unlocks Commanding Shadow
-- Essences (4439) for Void Auras and the SDKA Gift shop.
--
-- One metal-upgrade helper serves all three weapon metals (the
-- partial hex quest, the full buy at dwarfhold 434, the forge
-- key); Skua inlines the same blocks per weapon. Skua's
-- EquipClass swaps are not ported, as in the other ports: fights
-- use the equipped class, so bring a solo-capable one for the
-- kit bosses (Dai Tengu, Greenguard Dragon, ProtoSartorium,
-- Kitsune, who is fought with the story rules published).

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local MineCrafting = require("lib.minecrafting")
local EldersBlood = require("bots.dailies.elders-blood")
local RankUp = require("bots.farm.rank-up-class")

local ARMOR = "Sepulchure's DoomKnight Armor"
local ARMOR_ID = 14474
local DSO = "Dark Spirit Orb"
local CSO = "Corrupt Spirit Orb"
local DARK_ENERGY = "Dark Energy"
local DOOM_SHOP = 423
local DOOM_MAP = "necropolis"
local FORGE_SHOP = 434
local FORGE_MAP = "dwarfhold"

local METALS = {
    Arsenic = { partial = "Accursed Arsenic",
        full = "Accursed Arsenic of Doom", upgradeQuest = 2110, forgeQuest = 2137 },
    Beryllium = { partial = "Baneful Beryllium",
        full = "Baneful Beryllium of Doom", upgradeQuest = 2111, forgeQuest = 2138 },
    Chromium = { partial = "Calamitous Chromium",
        full = "Calamitous Chromium of Doom", upgradeQuest = 2112, forgeQuest = 2139 },
    Palladium = { partial = "Pernicious Palladium",
        full = "Pernicious Palladium of Doom", upgradeQuest = 2113, forgeQuest = 2140 },
    Rhodium = { partial = "Reprehensible Rhodium",
        full = "Reprehensible Rhodium of Doom", upgradeQuest = 2114, forgeQuest = 2141 },
    Thorium = { partial = "Treacherous Thorium",
        full = "Treacherous Thorium of Doom", upgradeQuest = 2115, forgeQuest = 2142 },
    Mercury = { partial = "Malefic Mercury",
        full = "Malefic Mercury of Doom", upgradeQuest = 2116, forgeQuest = 2143 },
}
local METAL_NAMES = { "Arsenic", "Beryllium", "Chromium", "Palladium",
    "Rhodium", "Thorium", "Mercury" }

local doomSquireWK, doomSoldierWK, doomKnightWK
local upgradeMetal, ominousAura, pinpointBroadsword, pinpointBow, pinpointPieces
local necroticDaggers, necroticBroadsword, necroticBow

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function have(item, qty)
    return bot.inventory.count(item) >= (qty or 1)
end

local function runSteps(steps)
    for _, step in ipairs(steps) do
        local ok, err, capped = step()
        if not ok then return false, err, capped end
    end
    return true
end

local function huntStep(step)
    print("SepulchuresDoomKnightArmor: hunting " .. tostring(step.item)
        .. " x" .. (step.qty or 1) .. " in " .. tostring(step.map)
        .. (step.cell and (" " .. step.cell) or "")
        .. " (" .. bot.inventory.count(step.item) .. "/" .. (step.qty or 1) .. ")")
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
    print("SepulchuresDoomKnightArmor: farming " .. item
        .. " in battleunderb (" .. bot.inventory.count(item) .. "/" .. qty .. ")")
    local ok, err = Shared.huntInCell("battleunderb", "Enter", "Spawn", nil,
        item, qty, { timeout = false })
    if not ok then return false, err end
    return true
end

local function doomMerge(item, qty)
    return Shared.buyAndWait(DOOM_SHOP, DOOM_MAP, item, qty)
end

local function turninNeed(q)
    local data = q.data()
    if not data or not data.turnin or #data.turnin == 0 then return nil end
    return data.turnin[1]
end

-- Dark Spirit Orbs

local function pennyOrbs(quant)
    -- A stale DoomCoin stack sticks the quest counter, so sell
    -- held DoomCoins before starting (Skua does the same).
    pcall(function()
        local held = bot.inventory.count("DoomCoin")
        if held > 0 then
            bot.shop(276, "doomwood"):open()
            bot.inventory.sell("DoomCoin", held)
        end
    end)
    bot.drop.add(DSO)
    bot.drop.add("DoomCoin")
    print("SepulchuresDoomKnightArmor: Dark Spirit Orbs via "
        .. "A Penny for Your Foughts (2089) to " .. quant)
    return Shared.cycleQuest(2089, DSO, quant, nil, function()
        local q = bot.quest(2089)
        local target = bot.inventory.count("DoomCoin") + 20
        local ok, err = Shared.huntInCell("maul", "r7", "Left", "Shelleton",
            "DoomCoin", target, { timeout = false, quest = q })
        if not ok then return false, err end
        return true
    end)
end

local function darkOrbs(quant)
    print("SepulchuresDoomKnightArmor: Dark Spirit Orbs via "
        .. "Dark Spirit Orbs (2065) to " .. quant)
    bot.drop.add(DSO)
    bot.drop.add(DARK_ENERGY)
    while not have(DSO, quant) do
        local q, acceptErr = Shared.acceptQuest(2065)
        if not q then
            return false, "quest 2065 did not accept: "
                .. tostring(acceptErr)
        end
        local before = bot.inventory.count(DSO) + bot.inventory.count(DARK_ENERGY)
        local ok, err = runSteps(huntSteps({
            { map = "bludrut2", monster = "Shadow Creeper",
                item = "Shadow Creeper Enchant", qty = 1 },
            { map = "bludrut4", monster = "Shadow Serpent",
                item = "Shadow Serpent Scythe", qty = 1 },
            { map = "ruins", monster = "Dark Witch",
                item = "Shadow Whiskers", qty = 6 },
        }))
        if not ok then return false, err end
        if q.isReady() then
            local turned, turnErr = Shared.turnIn(q,
                { register_rewards = true })
            if not turned then
                return false, "quest 2065 turn-in failed: "
                    .. tostring(turnErr)
            end
        end
        if have(DARK_ENERGY, 5000) and not have(DSO, quant) then
            local bought, buyErr = doomMerge(DSO, 100)
            if not bought then return false, buyErr end
        end
        if bot.inventory.count(DSO) + bot.inventory.count(DARK_ENERGY) <= before
            and not have(DSO, quant) then
            return false, "Dark Spirit Orbs (2065) made no progress at "
                .. bot.inventory.count(DSO) .. "/" .. quant
        end
    end
    return true
end

local dsoMethod = "penny"

local function farmDSO(quant)
    if have(DSO, quant) then return true end
    if dsoMethod == "dark" then return darkOrbs(quant) end
    return pennyOrbs(quant)
end

-- Hard Core Metals unlock (quests 2069-2090)

local function buyClassById(shopId, map, itemId)
    local shop = bot.shop(shopId, map)
    local before = bot.inventory.count(itemId)
    local called, bought, err = pcall(function() return shop:buyId(itemId) end)
    if not called then
        return false, "shop " .. shopId .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(itemId, before + 1, { timeout = 5000 }) then
        return false, "item " .. itemId .. " did not arrive after buying it"
    end
    return true
end

local function unlockHardCore()
    if not Shared.chainCompleted(bot.quest(2069)) then
        print("SepulchuresDoomKnightArmor: Sepulchure's Armor (2069)")
        local ok, err, capped = Class.runQuest(2069, {
            { run = function() return farmDSO(40) end },
            { run = function()
                return Shared.buyAndWait(100, "shadowfall", "DoomKnight Hood")
            end },
        })
        if not ok then return false, err, capped end
        pcall(function()
            bot.inventory.bankDeposit("Experimental Dark Item")
        end)
    end

    local doomQuest = bot.inventory.count(8523) > 0 and 2086 or 2087
    if not Shared.chainCompleted(bot.quest(doomQuest)) then
        print("SepulchuresDoomKnightArmor: The Doom that Looms ("
            .. doomQuest .. ")")
        if not bot.inventory.owns(8523) and not bot.inventory.owns(2083) then
            local ok, err = Shared.buyAndWait(176, "trainers", "Healer")
            if not ok then return false, err end
            if not RankUp.rankUpClass("Healer", { label = "SDKA" }) then
                return false, "Healer rank 10 not reached"
            end
            ok, err = Shared.buyAndWait(170, "trainers", "Warrior")
            if not ok then return false, err end
            if not RankUp.rankUpClass("Warrior", { label = "SDKA" }) then
                return false, "Warrior rank 10 not reached"
            end
            ok, err = buyClassById(100, "shadowfall", 2083)
            if not ok then return false, err end
        end
        if not RankUp.rankUpClass("DoomKnight", { label = "SDKA" }) then
            return false, "DoomKnight rank 10 not reached"
        end
        local equipped, equipErr = Class.equipClass("DoomKnight")
        if not equipped then
            return false, "DoomKnight equip: " .. tostring(equipErr)
        end
        local ok, err = Class.runQuest(doomQuest, {})
        if not ok then return false, err end
        if bot.player.class ~= "DoomKnight" then
            pcall(function()
                bot.inventory.bankDeposit(
                    bot.inventory.owns(8523) and 8523 or 2083)
            end)
        end
    end

    if not Shared.chainCompleted(bot.quest(2088)) then
        print("SepulchuresDoomKnightArmor: Toiling with Terror (2088)")
        local q, acceptErr = Shared.acceptQuest(2088)
        if not q then
            return false, "quest 2088 did not accept: " .. tostring(acceptErr)
        end
        local ok, err, capped = EldersBlood.ensure(1)
        if not ok then return false, err, capped end
        ok, err = huntStep({ map = "battleundera", monster = "Bone Terror",
            item = "Shadow Terror Axe", qty = 1 })
        if not ok then return false, err end
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest 2088 turn-in failed: " .. tostring(turnErr)
        end
        pcall(function() bot.inventory.bankDeposit("Elders' Blood") end)
    end

    if not Shared.chainCompleted(bot.quest(2089)) then
        print("SepulchuresDoomKnightArmor: A Penny for Your Foughts (2089)")
        local ok, err = pennyOrbs(bot.inventory.count(DSO) + 1)
        if not ok then return false, err end
    end

    if not Shared.chainCompleted(bot.quest(2090)) then
        print("SepulchuresDoomKnightArmor: Dark Spirit Donation (2090)")
        local ok, err, capped = Class.runQuest(2090, {
            { run = function() return farmDSO(100) end },
            { map = "necrocavern", monster = "Shadow Imp",
                item = "Dark Skull", qty = 1 },
        })
        if not ok then return false, err, capped end
    end
    return true
end

-- Weapon kits (quests 2144 / 2164 / 2165)

function doomSquireWK(quant)
    quant = quant or 1
    if have("DoomSquire Weapon Kit", quant) then return true end
    -- 2144 hides behind a pre-quest; Skua reads 2164 unlocked as
    -- the readiness signal and upgrades a held metal otherwise.
    if not bot.quest(2164).isUnlocked() then
        print("SepulchuresDoomKnightArmor: unlocking DoomSquire "
            .. "Weapon Kit via a metal upgrade")
        local metal = "Arsenic"
        for _, name in ipairs(METAL_NAMES) do
            if bot.inventory.count(name) > 0
                or bot.inventory.count(name, "bank") > 0 then
                metal = name
                break
            end
        end
        local ok, err, capped = upgradeMetal(metal)
        if not ok then return false, err, capped end
    end
    bot.drop.add("DoomSquire Weapon Kit")
    return Shared.cycleQuest(2144, "DoomSquire Weapon Kit", quant,
        "DoomSquire Weapon Kit", function()
            local steps = {
                function()
                    if have("Iron Hammer") then return true end
                    if bot.inventory.count(319) > 0 then
                        return Shared.buyAndWait(179, "swordhaven",
                            "Iron Hammer")
                    end
                    return huntStep({ map = "battleundera",
                        monster = "Skeletal Warrior", item = "Iron Hammer",
                        qty = 1 })
                end,
            }
            for _, step in ipairs(huntSteps({
                { map = "sandcastle", monster = "War Mummy",
                    item = "War Mummy Wrap", qty = 1 },
                { map = "noobshire", monster = "Horc Noob",
                    item = "Noob Blade Oil", qty = 1 },
                { map = "farm", monster = "Scarecrow",
                    item = "Burlap Cloth", qty = 4 },
                { map = "lair", monster = "Bronze Draconian",
                    item = "Bronze Brush", qty = 1 },
                { map = "bludrut", monster = "Rock Elemental",
                    item = "Elemental Stone Sharpener", qty = 1 },
                { map = "nulgath", monster = "Dark Makai",
                    item = "Dark Makai Lacquer Finish", qty = 1 },
            })) do
                steps[#steps + 1] = step
            end
            return runSteps(steps)
        end)
end

function doomSoldierWK(quant)
    quant = quant or 1
    if have("DoomSoldier Weapon Kit", quant) then return true end
    if not bot.quest(2164).isUnlocked() then
        print("SepulchuresDoomKnightArmor: unlocking DoomSoldier "
            .. "Weapon Kit via DoomSquire")
        local ok, err, capped = doomSquireWK(1)
        if not ok then return false, err, capped end
    end
    bot.drop.add("DoomSoldier Weapon Kit")
    return Shared.cycleQuest(2164, "DoomSoldier Weapon Kit", quant,
        "DoomSoldier Weapon Kit", function()
            return runSteps(huntSteps({
                { map = "cornelis", monster = "Stone Golem",
                    item = "Stone Hammer", qty = 1 },
                { map = "hachiko", monster = "Dai Tengu",
                    item = "Superior Blade Oil", qty = 1 },
                { map = "vordredboss", monster = "Shadow Vordred",
                    item = "Shadow Lacquer Finish", qty = 1 },
                { map = "anders", monster = "Copper Sky Pirate",
                    item = "Copper Awl", qty = 1 },
                { map = "necrocavern", monster = "Shadow Imp",
                    item = "Shadowstone Sharpener", qty = 1 },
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

function doomKnightWK(item, quant)
    item = item or "DoomKnight Weapon Kit"
    quant = quant or 1
    if have(item, quant) then return true end
    if not bot.quest(2165).isUnlocked() then
        print("SepulchuresDoomKnightArmor: unlocking DoomKnight "
            .. "Weapon Kit via DoomSoldier")
        local ok, err, capped = doomSoldierWK(1)
        if not ok then return false, err, capped end
    end
    bot.drop.add(item)
    Shared.updateChain(999)
    return Shared.cycleQuest(2165, item, quant, item, function()
        local ok, err, capped = runSteps(huntSteps({
            { map = "boxes", cell = "Boss", pad = "Left",
                monster = "Sneeviltron", item = "Grumpy Warhammer", qty = 1 },
            { map = "sandcastle", cell = "r7", pad = "Left",
                monster = "Chaos Sphinx", item = "Gold Brush", qty = 1 },
            { map = "crashsite", cell = "Boss", pad = "Left",
                monster = "ProtoSartorium",
                item = "Non-abrasive Power Powder", qty = 1 },
            { map = "necrocavern", cell = "r13", pad = "Left",
                monster = "Shadow Dragon", item = "ShadowDragon Hide",
                qty = 3 },
            { map = "dragonplane", cell = "r9", pad = "Left",
                monster = "Moganth", item = "Moganth's Stone Sharpener",
                qty = 1 },
            { map = "akiba", cell = "cave4boss", pad = "Left",
                monster = "Shadow Nukemichi", item = "Doom Lacquer Finish",
                qty = 1 },
            { map = "dreamnexus", cell = "r7", pad = "Left",
                monster = "Dark Wyvern", item = "Dark Wyvern Hide Travel Case",
                qty = 1 },
        }))
        if not ok then return false, err, capped end
        bot.combat.rules("Kitsune", "rules.kitsune")
        ok, err = huntStep({ map = "kitsune", cell = "Boss", pad = "Left",
            monster = "Kitsune", item = "No. 1337 Blade Oil", qty = 1 })
        if not ok then return false, err end
        return true
    end)
end

-- Metal upgrades (hex quests 2110-2116, forge keys 2137-2143)

function upgradeMetal(metalName)
    local spec = METALS[metalName]
    if not spec then return false, "unknown metal " .. tostring(metalName) end
    if have(spec.full) and Shared.chainCompleted(bot.quest(spec.forgeQuest))
        and bot.quest(2144).isUnlocked() then
        return true
    end

    if not have(spec.full) then
        if not have(spec.partial) then
            bot.drop.add(spec.partial)
            local q, acceptErr = Shared.acceptQuest(spec.upgradeQuest)
            if not q then
                return false, "quest " .. spec.upgradeQuest
                    .. " did not accept: " .. tostring(acceptErr)
            end
            local ok, err, capped = runSteps(huntSteps({
                { map = "bludrut4", monster = "Shadow Serpent",
                    item = DARK_ENERGY, qty = 26 },
            }))
            if not ok then return false, err, capped end
            if not Shared.ensureBag(metalName, 1) then
                ok, err, capped = MineCrafting.ensureHardCore(metalName, 1)
                if not ok then
                    return false, err, capped
                end
            end
            ok, err, capped = runSteps({
                function() return farmDSO(6) end,
                function()
                    return huntStep({ map = "arcangrove",
                        monster = "Seed Spitter", item = "Deadly Knightshade",
                        qty = 16 })
                end,
            })
            if not ok then return false, err, capped end
            local before = bot.inventory.count(spec.partial)
            local turned, turnErr = Shared.turnIn(q,
                { register_rewards = true })
            if not turned then
                return false, "quest " .. spec.upgradeQuest
                    .. " turn-in failed: " .. tostring(turnErr)
            end
            if not Shared.waitFor(spec.partial, before + 1,
                { timeout = 5000 }) then
                return false, spec.partial .. " did not arrive after quest "
                    .. spec.upgradeQuest .. " turn-in"
            end
        end

        local ok, err, capped
        if not bot.quest(2165).isUnlocked() then
            local missingAuras = math.max(0, 2 - bot.inventory.count("Ominous Aura"))
            local requiredOrbs = 5 + missingAuras * 50
            if bot.inventory.count(CSO) < requiredOrbs then
                local missingOrbs = requiredOrbs - bot.inventory.count(CSO)
                ok, err, capped = farmDSO(missingOrbs * 100)
                if not ok then return false, err, capped end
                ok, err = doomMerge(CSO, missingOrbs)
                if not ok then return false, err end
            end
            if missingAuras > 0 then
                ok, err = doomMerge("Ominous Aura", missingAuras)
                if not ok then return false, err end
            end
        else
            ok, err, capped = runSteps({
                function() return doomKnightWK(CSO, 5) end,
                function() return doomKnightWK("Ominous Aura", 2) end,
            })
            if not ok then return false, err, capped end
        end
        ok, err = Shared.buyAndWait(FORGE_SHOP, FORGE_MAP, spec.full)
        if not ok then return false, err end
    end

    if not Shared.chainCompleted(bot.quest(spec.forgeQuest)) then
        print("SepulchuresDoomKnightArmor: forge key for " .. metalName
            .. " (quest " .. spec.forgeQuest .. ")")
        bot.drop.add(spec.full)
        local q, acceptErr = Shared.acceptQuest(spec.forgeQuest)
        if not q then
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

-- Pinpoint quests (2181-2186): 10 DoomKnight Armor Pieces a turn-in

function pinpointPieces(questId, items, quants)
    for i, item in ipairs(items) do
        local ok, err = Shared.cycleQuest(questId, item, quants[i], item,
            function()
                local q = bot.quest(questId)
                local target = bot.inventory.count("DoomKnight Armor Piece") + 10
                print("SepulchuresDoomKnightArmor: pinpoint " .. questId
                    .. ": hunting DoomKnight Armor Piece in lycan r4 ("
                    .. (target - 10) .. "/" .. target .. ")")
                local hunted, huntErr = Shared.huntInCell("lycan", "r4",
                    "Left", nil, "DoomKnight Armor Piece", target,
                    { timeout = false, quest = q })
                if not hunted then return false, huntErr end
                return true
            end)
        if not ok then return false, err end
    end
    return true
end

function ominousAura(quant)
    quant = quant or 5
    if have("Ominous Aura", quant) then return true end
    if have("Necrotic Daggers of Destruction") then
        return pinpointPieces(2181, { "Ominous Aura" }, { quant })
    end
    if have("Necrotic Mace of Misery") then
        return pinpointPieces(2185, { "Ominous Aura" }, { quant })
    end
    if have("Necrotic Scythe of Scourge") then
        return pinpointPieces(2184, { "Ominous Aura" }, { quant })
    end
    local ok, err, capped = necroticDaggers()
    if not ok then return false, err, capped end
    return pinpointPieces(2181, { "Ominous Aura" }, { quant })
end

function pinpointBroadsword(quant)
    quant = quant or 1
    if have("Diabolical Aura", quant) then return true end
    if not bot.inventory.owns("Necrotic Broadsword of Bane") then
        local ok, err, capped = necroticBroadsword()
        if not ok then return false, err, capped end
    end
    if not bot.inventory.owns("Necrotic Broadsword of Bane") then
        return false, "Necrotic Broadsword of Bane still not owned, "
            .. "most likely missing Daily metal stuffs, stopping", true
    end
    return pinpointPieces(2183, { "Diabolical Aura" }, { quant })
end

function pinpointBow(dsoQuant, csoQuant)
    if have(DSO, dsoQuant) and have(CSO, csoQuant) then return true end
    if not bot.inventory.owns("Necrotic Bow of the Shadow") then
        local ok, err, capped = necroticBow()
        if not ok then return false, err, capped end
    end
    if not bot.inventory.owns("Necrotic Bow of the Shadow") then
        return false, "Necrotic Bow of the Shadow still not owned, "
            .. "most likely missing Daily metal stuffs, stopping", true
    end
    return pinpointPieces(2186, { DSO, CSO }, { dsoQuant, csoQuant })
end

-- Weapon tiers (Doom Merge shop 423)

function necroticDaggers()
    if have("Necrotic Daggers of Destruction") then return true end
    if not have("Necrotic Daggers of Destruction")
        and not have("Shadow Daggers of Destruction")
        and not have("Daggers of Destruction") then
        local ok, err, capped = runSteps({
            function() return upgradeMetal("Arsenic") end,
            function() return doomSquireWK(1) end,
            function() return farmDSO(50) end,
            function() return doomMerge("Daggers of Destruction") end,
        })
        if not ok then return false, err, capped end
    end
    if have("Daggers of Destruction") then
        local ok, err, capped = runSteps({
            function() return doomSoldierWK(1) end,
            function() return doomKnightWK("Ominous Aura", 1) end,
            function() return doomMerge("Shadow Daggers of Destruction") end,
        })
        if not ok then return false, err, capped end
    end
    if have("Shadow Daggers of Destruction") then
        return runSteps({
            function() return doomKnightWK() end,
            function() return doomMerge("Necrotic Daggers of Destruction") end,
        })
    end
    return true
end

function necroticBroadsword()
    if have("Necrotic Broadsword of Bane") then return true end
    if not have("Necrotic Daggers of Destruction") then
        local ok, err, capped = necroticDaggers()
        if not ok then return false, err, capped end
    end
    if not have("Necrotic Broadsword of Bane")
        and not have("Shadow Broadsword of Bane")
        and not have("Broadsword of Bane") then
        local ok, err, capped = runSteps({
            function() return upgradeMetal("Chromium") end,
            function()
                if have("Diabolical Aura") then return true end
                local o, e, c = ominousAura(25)
                if not o then return false, e, c end
                return doomMerge("Diabolical Aura")
            end,
            function() return doomKnightWK(CSO, 1) end,
            function() return doomKnightWK(DSO, 20) end,
            function() return doomSquireWK(1) end,
            function() return doomMerge("Broadsword of Bane") end,
        })
        if not ok then return false, err, capped end
    end
    if have("Broadsword of Bane") then
        local ok, err, capped = runSteps({
            function() return doomKnightWK(CSO, 1) end,
            function() return ominousAura(1) end,
            function() return doomSoldierWK(1) end,
            function() return doomMerge("Shadow Broadsword of Bane") end,
        })
        if not ok then return false, err, capped end
    end
    if have("Shadow Broadsword of Bane") then
        return runSteps({
            function() return doomKnightWK() end,
            function() return doomMerge("Necrotic Broadsword of Bane") end,
        })
    end
    return true
end

function necroticBow()
    if have("Necrotic Bow of the Shadow") then return true end
    if not have("Necrotic Broadsword of Bane") then
        local ok, err, capped = necroticBroadsword()
        if not ok then return false, err, capped end
    end
    if not have("Necrotic Bow of the Shadow")
        and not have("ShadowBow of the Shadows")
        and not have("Bow to the Shadows") then
        local ok, err, capped = runSteps({
            function() return upgradeMetal("Rhodium") end,
            function() return doomSquireWK(1) end,
            function() return doomKnightWK(CSO, 1) end,
            function() return doomKnightWK(DSO, 13) end,
            function() return pinpointBroadsword(1) end,
            function() return battleUnderB("Undead Energy", 17) end,
            function() return doomMerge("Bow to the Shadows") end,
        })
        if not ok then return false, err, capped end
    end
    if have("Bow to the Shadows") then
        local ok, err, capped = runSteps({
            function() return doomSoldierWK(1) end,
            function() return doomKnightWK(CSO, 1) end,
            function()
                return huntStep({ map = "bludrut4", monster = "Shadow Serpent",
                    item = DARK_ENERGY, qty = 50 })
            end,
            function() return doomMerge("ShadowBow of the Shadows") end,
        })
        if not ok then return false, err, capped end
    end
    if have("ShadowBow of the Shadows") then
        return runSteps({
            function() return doomKnightWK() end,
            function() return doomMerge("Necrotic Bow of the Shadow") end,
        })
    end
    return true
end

local function summoning()
    if bot.inventory.owns(ARMOR_ID) then return true end
    local ok, err, capped = runSteps({
        function() return pinpointBow(500, 250) end,
        function() return ominousAura(125) end,
        function() return pinpointBroadsword(75) end,
        function() return pinpointPieces(2181, { "Doom Aura" }, { 1 }) end,
    })
    if not ok then return false, err, capped end

    if not have("Experimental Dark Item") then
        print("SepulchuresDoomKnightArmor: Experimental Dark Item "
            .. "via the hood (quest 2069)")
        ok, err, capped = runSteps({
            function() return pinpointBow(50, 0) end,
            function()
                return Shared.buyAndWait(100, "shadowfall", "DoomKnight Hood")
            end,
        })
        if not ok then return false, err, capped end
        local before = bot.inventory.count("Experimental Dark Item")
        ok, err = Class.runQuest(2069, {}, { skipCompleted = false })
        if not ok then return false, err end
        if not Shared.waitFor("Experimental Dark Item", before + 1,
            { timeout = 5000 }) then
            return false, "Experimental Dark Item did not arrive after quest 2069"
        end
    end

    ok, err, capped = runSteps({
        function() return doomKnightWK() end,
    })
    if not ok then return false, err, capped end

    bot.drop.add(ARMOR)
    local q, acceptErr = Shared.acceptQuest(2187)
    if not q then
        return false, "quest 2187 did not accept: " .. tostring(acceptErr)
    end
    local need = turninNeed(q)
    ok, err = huntStep({ map = "ruins", monster = "Dark Elemental",
        item = need and need.item or "Heart of Darkness",
        qty = need and need.qty or 1 })
    if not ok then return false, err end
    local before = bot.inventory.count(ARMOR)
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest 2187 turn-in failed: " .. tostring(turnErr)
    end
    if not Shared.waitFor(ARMOR, before + 1, { timeout = 5000 }) then
        return false, ARMOR .. " did not arrive after quest 2187"
    end
    return true
end

function M.getSDKA(opts)
    opts = opts or {}
    dsoMethod = opts.dsoMethod or "penny"

    if bot.inventory.owns(ARMOR_ID) then
        print("SepulchuresDoomKnightArmor: already owned")
        return true
    end
    if not engine.player.upgraded then
        return false, "members only: Sepulchure's DoomKnight Armor "
            .. "requires membership"
    end

    local ok, err, capped = unlockHardCore()
    if not ok then return false, err, capped end

    -- Skua banks the day's metal for the first missing weapon
    -- chain before building; a spent daily stops here for today.
    local metal = nil
    if not bot.inventory.owns("Daggers of Destruction")
        and not bot.inventory.owns("Shadow Daggers of Destruction")
        and not bot.inventory.owns("Necrotic Daggers of Destruction") then
        metal = "Arsenic"
    elseif not bot.inventory.owns("Broadsword of Bane")
        and not bot.inventory.owns("Shadow Broadsword of Bane")
        and not bot.inventory.owns("Necrotic Broadsword of Bane") then
        metal = "Chromium"
    elseif not bot.inventory.owns("Bow to the Shadows")
        and not bot.inventory.owns("ShadowBow of the Shadows")
        and not bot.inventory.owns("Necrotic Bow of the Shadow") then
        metal = "Rhodium"
    end
    if metal then
        print("SepulchuresDoomKnightArmor: banking today's " .. metal
            .. " (Hard Core Metals)")
        ok, err, capped = MineCrafting.ensureHardCore(metal, 1)
        if not ok then return false, err, capped end
        pcall(function() bot.inventory.bankDeposit(metal) end)
        -- upgradeMetal draws the banked metal back via ensureBag.
    end

    print("SepulchuresDoomKnightArmor: Necrotic Daggers of Destruction")
    ok, err, capped = necroticDaggers()
    if not ok then return false, err, capped end
    print("SepulchuresDoomKnightArmor: Necrotic Broadsword of Bane")
    ok, err, capped = necroticBroadsword()
    if not ok then return false, err, capped end
    print("SepulchuresDoomKnightArmor: Necrotic Bow of the Shadow")
    ok, err, capped = necroticBow()
    if not ok then return false, err, capped end
    print("SepulchuresDoomKnightArmor: Summoning Sepulchure's Armor (2187)")
    ok, err, capped = summoning()
    if not ok then return false, err, capped end
    print("SepulchuresDoomKnightArmor: acquired")
    return true
end

M.acquire = M.getSDKA
M.doAll = M.getSDKA

function M.main()
    local method = input("Dark Spirit Orb Quest",
        "A Penny for Your Foughts")
    local ok, err, capped = M.getSDKA({
        dsoMethod = method == "Dark Spirit Orbs" and "dark" or "penny",
    })
    if not ok then
        print("SepulchuresDoomKnightArmor: " .. tostring(err))
        print("SepulchuresDoomKnightArmor: not acquired")
        return capped == true
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
