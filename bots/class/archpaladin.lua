--- name: ArchPaladin Class
--- keywords: archpaladin, arch paladin, class, paladin, silver paladin, templar, tank, darkthronehub

-- ArchPaladin class unlock, ported from Good/ArchPaladin.cs. Runs the Good
-- reputation farm first, then the slot 219 chain: for non-members 5463-5466,
-- for members (upgraded accounts) the Legendary/Silver Paladin chain
-- depending on whether Silver Paladin is owned, then 5467-5470 for everyone,
-- and buys the class (item 36920) from shop 1303 in darkthronehub.
--
-- Reused instead of reimplemented: Good and SpellCrafting reputation
-- (bots/rep/good, bots/rep/spellcrafting), Gold Vouchers for the Arcane Quill
-- (lib/gold-voucher), and the quest/hunt/collect/shop helpers in lib/shared
-- and lib/bot. Prerequisites with no reusable module yet are inlined below:
-- BattleUnder A-C plus the mine-crafting unlock (2066-2084) and 1000 Undead
-- Energy for 5464 (with the doomvault Binky door chain point, quest 2954),
-- Xan's Lair for 5469, and the Paladin unlock for members.
--
-- Not ported, matching the other class ports: Skua's EquipClass choices and
-- boosts (fights use the equipped class), its gold farm (the 500k Exalted
-- Paladin Seals and the 100k voucher gold must already be held; the script
-- stops and says so), and the final class rank-up. Warrior and Healer are
-- ranked to 10 for the Paladin shop, the way Dragonslayer General ranks its
-- base class, because the shop turn-in needs it.

local IS_MAIN = bot.isMain()

local M = {}

local CLASS = "ArchPaladin"
local CLASS_ITEM = 36920
local SHOP = 1303
local SHOP_MAP = "darkthronehub"
local SEAL_SHOP = 1308
local SEAL = "Exalted Paladin Seal"
local SEAL_GOLD = 500000
local SCROLL = "Scroll of Ethereal Slumber"
local SCROLL_QUEST = 2347
local SPIRIT_ORB = "Spirit Orb"
local SPIRIT_ORB_QTY = 100
local UNDEAD_ENERGY_QTY = 1000
local RANK_10_CP = 302500

local Good = require("bots.rep.good")
local Shared = require("lib.shared")
local Spellcrafting = require("bots.rep.spellcrafting")
local Voucher = require("lib.gold-voucher")

local function nameKey(text)
    return tostring(text or ""):lower()
end

local function chainCompleted(q)
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return q.isCompleted() end
    return bot.questValue(data.slot) >= (data.value or 0)
end

local function ensureGold(amount, purpose)
    local gold = engine.player.gold or 0
    if gold >= amount then return true end
    return false, "needs " .. amount .. " gold for " .. purpose .. ", holding " .. gold
        .. " (there is no gold farm here, so bring the gold first)"
end

-- One shop buy for a quest item: unequip it first when it is worn, since a
-- turn-in refuses equipped requirements.
local function buyQuestItem(plan)
    if bot.inventory.count(plan.item) >= 1 then return true end
    if bot.inventory.count(plan.item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(plan.item)
        if not ok then return false, err end
        local spent = 0
        while bot.inventory.count(plan.item, "equipped") > 0 and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        if bot.inventory.count(plan.item, "equipped") > 0 then
            return false, tostring(plan.item) .. " is still equipped"
        end
    end
    if Shared.ensureBag(plan.item, 1) then return true end
    local before = bot.inventory.count(plan.item)
    local called, bought, err = pcall(function()
        return bot.shop(plan.shop, plan.map):buy(plan.item, 1)
    end)
    if not called then
        return false, "shop " .. plan.shop .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(plan.item, before + 1, { timeout = 5000 }) then
        return false, tostring(plan.item) .. " did not arrive after buying it"
    end
    return true
end

-- Runs one quest: accept, then its steps in order (hunts with an optional
-- map/cell/pad, collects, buys, or a `run` function), then turn it in.
-- opts.choice prefers a reward by name or id. Answers true, or false and
-- the reason.
local function runQuest(id, steps, opts)
    opts = opts or {}
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if chainCompleted(q) then
        print("ArchPaladin: quest " .. id .. " is already completed")
        return true
    end
    local accepted, acceptErr = Shared.acceptQuest(id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. id .. " did not accept: " .. tostring(acceptErr)
        end
        return true
    end
    q = accepted
    for _, step in ipairs(steps or {}) do
        local ok, err
        if step.run then
            ok, err = step.run()
        elseif step.collect then
            ok, err = Shared.collectMapItems(step.map, step.collect)
        elseif step.buy then
            ok, err = buyQuestItem(step.buy)
        else
            ok, err = Shared.huntItem(step.map, step)
        end
        if not ok then
            return false, "quest " .. id .. " " .. tostring(err or "step failed")
        end
    end
    local choice
    if opts.choice then
        choice = q.rewardChoice(opts.choice)
    else
        choice = q.rewardChoice()
    end
    local turned, turnErr = Shared.turnIn(q, { choice = choice, register_rewards = true })
    if not turned then
        return false, "quest " .. id .. " turn-in failed: " .. tostring(turnErr)
    end
    local data = q.data()
    if data and data.slot and data.slot > 0 and not chainCompleted(q) then
        if not q.waitChain() then
            return false, "quest " .. id .. " did not advance its chain slot"
        end
    end
    return true
end

local function runQuestList(list)
    for _, entry in ipairs(list) do
        local ok, err = runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("ArchPaladin: " .. tostring(err))
            return false
        end
    end
    return true
end

local function leaveXanTown()
    if engine.player.map and nameKey(engine.player.map) == "xantown" then
        bot.move("r12", "Left")
    end
    return true
end

-- BattleUnder A-C (slot 24, quests 374-939), the prerequisite SoulSearching
-- runs before farming Spirit Orbs.
local BATTLE_UNDER = {
    { id = 374, steps = {
        { map = "battleundera", monster = "Skeletal Warrior", item = "Yara's Ring", qty = 1 },
    } },
    { id = 375, steps = {
        { map = "battleundera", monster = "Skeletal Warrior", item = "Skeletal Claymore", qty = 6 },
        { map = "battleundera", monster = "Skeletal Warrior", item = "Bony Chestplate", qty = 3 },
    } },
    { id = 376, steps = {
        { map = "battleundera", monster = "Bone Terror", item = "Bone Terror's Head", qty = 1 },
    } },
    { id = 377, steps = {
        { map = "battleundera", monster = "Skeletal Warrior", item = "Unidentified Weapon", qty = 1 },
    } },
    { id = 689, steps = {
        { map = "battleunderb", monster = "Skeleton Warrior", item = "Glowing Wood Fragment", qty = 6 },
    } },
    { id = 690, steps = {
        { map = "battleunderb", monster = "Skeleton Warrior", item = "Shining Crystal Fragment", qty = 6 },
    } },
    { id = 691, steps = {
        { map = "battleunderb", monster = "Skeleton Warrior", item = "Pitted Stone Fragment", qty = 6 },
    } },
    { id = 692, steps = {
        { map = "battleunderb", monster = "Undead Champion", item = "Key of the Void", qty = 1 },
    } },
    { id = 935, steps = {
        { map = "battleunderb", collect = { { send = 253, item = "Rune Portal Unlocked", qty = 1 } } },
    } },
    { id = 936, steps = {
        { map = "battleunderc", monster = "Blue Crystalized Undead", item = "Crystal Skelly Bone", qty = 8 },
    } },
    { id = 937, steps = {
        { map = "battleunderc", monster = "Blue Crystalized Undead", item = "Crystal Core", qty = 12 },
    } },
    { id = 938, steps = {
        { map = "battleunderc", monster = "Crystalized Jellyfish", item = "Captured Crystallized Jellyfish", qty = 1 },
    } },
    { id = 939, steps = {
        { map = "battleundera", monster = "Bone Terror", item = "Bone Terror Soul", qty = 1 },
        { map = "battleunderb", monster = "Undead Champion", item = "Undead Champion Soul", qty = 1 },
        { map = "battleunderc", monster = "Crystalized Jellyfish", item = "Jellyfish Soul", qty = 1 },
    } },
}

local function battleUnder()
    if chainCompleted(bot.quest(939)) then return true end
    print("ArchPaladin: running BattleUnder quests 374-939")
    if not runQuestList(BATTLE_UNDER) then return false end
    print("ArchPaladin: BattleUnder complete")
    return true
end

local SOUL_FARM = {
    { map = "battleunderc", cell = "r5", pad = "Left", monster = "Crystalized Jellyfish" },
    { map = "battleundera", cell = "r7", pad = "Left", monster = "Bone Terror" },
    { map = "battleunderb", cell = "r3", pad = "Right", monster = "Undead Champion" },
}

-- CoreBLOD.SpiritOrb by way of SoulSearching: with 2082, 2083 and 939
-- accepted, the three soul bosses drop Spirit Orbs until the bag holds 100.
local function farmSpiritOrbs()
    if bot.inventory.count(SPIRIT_ORB) >= SPIRIT_ORB_QTY then return true end
    if not chainCompleted(bot.quest(939)) then
        if not battleUnder() then
            return false, "BattleUnder did not complete"
        end
    end
    for _, id in ipairs({ 2082, 2083, 939 }) do
        Shared.acceptQuest(id)
    end
    bot.drop.add({ SPIRIT_ORB, "Bone Dust", "Undead Energy", "Cavern Celestite",
        "Undead Essence" })
    print("ArchPaladin: farming " .. SPIRIT_ORB_QTY .. " Spirit Orb (holding "
        .. bot.inventory.count(SPIRIT_ORB) .. ")")
    while bot.inventory.count(SPIRIT_ORB) < SPIRIT_ORB_QTY do
        for _, spot in ipairs(SOUL_FARM) do
            local arrived = bot.travel(spot.map, spot.cell, spot.pad)
            if arrived ~= false then
                bot.checkpoint()
                local result = bot.kill(spot.monster, { timeout = 120000 })
                bot.drop.pickup({ SPIRIT_ORB })
                if result ~= "killed" then bot.wait(500) end
            end
        end
        print("ArchPaladin: Spirit Orb " .. bot.inventory.count(SPIRIT_ORB)
            .. "/" .. SPIRIT_ORB_QTY)
    end
    bot.checkpoint(nil)
    return true
end

-- CoreBLOD.UnlockMineCrafting: handle and medal from the doomwood shop, the
-- two essence/dust quests, then 100 Spirit Orbs and a Celestial Compass.
local function unlockMineCrafting()
    if chainCompleted(bot.quest(2084)) then return true end
    print("ArchPaladin: unlocking undead crafting quests 2066-2084")
    local list = {
        { id = 2066, steps = {
            { buy = { shop = 276, map = "doomwood", item = "Blinding Light of Destiny Handle" } },
        } },
        { id = 2067, steps = {
            { buy = { shop = 276, map = "doomwood", item = "Bonegrinder Medal" } },
        } },
        { id = 2082, steps = {
            { map = "battleunderb", monster = "Skeleton Warrior", item = "Undead Essence", qty = 25 },
        }, opts = { choice = SPIRIT_ORB } },
        { id = 2083, steps = {
            { map = "battleunderb", monster = "Skeleton Warrior", item = "Bone Dust", qty = 40 },
        }, opts = { choice = SPIRIT_ORB } },
        { id = 2084, steps = {
            { run = farmSpiritOrbs },
            { map = "timevoid", monster = "Ephemerite", item = "Celestial Compass", qty = 1 },
        } },
    }
    if not runQuestList(list) then return false end
    print("ArchPaladin: undead crafting unlocked")
    return true
end

local function farmUndeadEnergy()
    Shared.withdrawBank("Undead Energy")
    if bot.inventory.count("Undead Energy") >= UNDEAD_ENERGY_QTY then return true end
    print("ArchPaladin: farming " .. UNDEAD_ENERGY_QTY .. " Undead Energy")
    local ok, err = Shared.huntInCell("battleunderb", "Enter", "Spawn", nil,
        "Undead Energy", UNDEAD_ENERGY_QTY)
    if not ok then return false, err end
    return true
end

-- Doomvault's doors are gated by its opening chain (slot 126): Binky's cell
-- r5 only opens once the chain reaches quest 2954's value, and a transfer
-- into the cell is refused before that on a first-time account. Skua's
-- Darkon scripts send UpdateQuest(2954) before joining Binky; only move
-- the chain forward here.
local function updateBinkyDoor()
    local q = bot.quest(2954)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest 2954 did not load: " .. tostring(why)
    end
    local data = q.data()
    if not data or not data.slot or data.slot < 0 or not data.value then
        return false, "quest 2954 has no chain slot"
    end
    if bot.questValue(data.slot) >= data.value then return true end
    engine.send("updateQuest", data.slot, data.value)
    if not q.waitChain(3000) then
        print("ArchPaladin: quest 2954 chain value did not update")
    end
    return true
end

-- XansLair.DoAll: the volcano levels (1242-1261, slot 53 values 1-20), the
-- Andesi and Scoria quests (1733-1740), then Warlic's library quests
-- (2151-2157). Collect sends are the map item ids Skua collects.
local XAN_VOLCANO = {
    { id = 1242, steps = {
        { map = "volcano", monster = "Lava Golem", item = "Charred Clue", qty = 7 },
    } },
    { id = 1243, steps = {
        { map = "volcano", collect = { { send = 526, item = "Eternal Ember", qty = 3 } } },
        { map = "volcano", monster = "Fire Imp", item = "Broiled Clue", qty = 7 },
    } },
    { id = 1244, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Cauterized Clue", qty = 1 },
    } },
    { id = 1245, steps = {
        { map = "volcano", collect = { { send = 527, item = "Blazing Campfire", qty = 8 } } },
        { map = "volcano", monster = "Lava Golem", item = "Blazing Clue", qty = 10 },
    } },
    { id = 1246, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Combustible Clue", qty = 1 },
    } },
    { id = 1247, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Flaming Clue", qty = 10 },
    } },
    { id = 1248, steps = {
        { map = "volcano", collect = { { send = 528, item = "Wisps of Smoke", qty = 12 } } },
    } },
    { id = 1249, steps = {
        { map = "volcano", monster = "Flamethrower Dwakel", item = "Toasted Clue", qty = 1 },
    } },
    { id = 1250, steps = {
        { map = "volcano", collect = { { send = 529, item = "Lava Shard", qty = 8 } } },
        { map = "volcano", monster = "Fire Imp", item = "Torched Clue", qty = 10 },
    } },
    { id = 1251, steps = {
        { map = "volcano", monster = "Flamethrower Dwakel", item = "Incincerated Clue", qty = 1 },
    } },
    { id = 1252, steps = {
        { map = "volcano", collect = { { send = 530, item = "Basalt Rock", qty = 10 } } },
        { map = "volcano", monster = "Fire Imp", item = "Melted Clue", qty = 10 },
    } },
    { id = 1253, steps = {
        { map = "volcano", monster = "Flame Elemental", item = "Ash-Covered Clue", qty = 1 },
    } },
    { id = 1254, steps = {
        { map = "volcano", collect = { { send = 531, item = "Kindling Log", qty = 12 } } },
    } },
    { id = 1255, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Roasted Clue", qty = 15 },
    } },
    { id = 1256, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Scorched Clue", qty = 1 },
    } },
    { id = 1257, steps = {
        { map = "volcano", collect = { { send = 532, item = "Flaming Torches", qty = 10 } } },
    } },
    { id = 1258, steps = {
        { map = "volcano", monster = "Flamethrower Dwakel", item = "Seared Clue", qty = 1 },
    } },
    { id = 1259, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Singed Clue", qty = 15 },
    } },
    { id = 1260, steps = {
        { map = "volcano", collect = { { send = 533, item = "Living Eternal Ember", qty = 6 } } },
        { map = "volcano", monster = "Fire Imp", item = "Smoking Clue", qty = 13 },
    } },
    { id = 1261, steps = {
        { map = "volcano", monster = "Magman", item = "Magman Defeated", qty = 1 },
    } },
}

local XAN_TOWN = {
    { id = 1733, steps = {
        { map = "xantown", collect = { { send = 922, item = "The Mill is Sealed", qty = 1 } } },
    } },
    { id = 1734, steps = {
        { map = "xantown", monster = "Fire Imp", item = "The Mill Key", qty = 1 },
    } },
    { id = 1735, steps = {
        { map = "xantown", monster = "Fire Imp", item = "Fire Monster Cleared", qty = 12 },
    } },
    { id = 1736, steps = {
        { map = "xantown", monster = "Fire Imp", item = "The Only Bucket In Town", qty = 1 },
    } },
    { id = 1737, steps = {
        { map = "xantown", collect = { { send = 923, item = "Blazing Inferno Doused", qty = 4 } } },
    } },
    { id = 1738, steps = {
        { map = "xantown", collect = { { send = 924, item = "Andesi's Pendant", qty = 1 } } },
    } },
    { id = 1739, steps = {
        { map = "xantown", collect = { { send = 925, item = "Deliver Pendant to Scoria", qty = 1 } } },
    } },
    { id = 1740, steps = {
        { run = leaveXanTown },
        { map = "xantown", monster = "Xan", item = "Got Some Xanswers", qty = 1 },
        { run = leaveXanTown },
    } },
}

local XAN_WARLIC = {
    { id = 2151, steps = {
        { map = "xancave", collect = { { send = 1220, item = "Library Door Located!", qty = 1 } } },
    } },
    { id = 2152, steps = {
        { map = "xancave", monster = "Lava Goblin", item = "Shurpu Fire Gem", qty = 10 },
    } },
    { id = 2153, steps = {
        { map = "xancave", collect = { { send = 1221, item = "Library Door Unlocked", qty = 1 } } },
    } },
    { id = 2154, steps = {
        { map = "xancave", monster = "Lava Goblin", item = "Monster Cleared", qty = 15 },
    } },
    { id = 2155, steps = {
        { map = "xancave", collect = { { send = 1223, item = "Board", qty = 8 } } },
        { map = "xancave", monster = "Lava Goblin", item = "Fire Salts", qty = 10 },
        { map = "xancave", monster = "Lava Goblin", item = "Fire Wire", qty = 10 },
    } },
    { id = 2156, steps = {
        { map = "xancave", monster = "Shurpu Ring Guardian", item = "Ring of Shurpu", qty = 1 },
    } },
    { id = 2157, steps = {
        { map = "xancave", collect = { { send = 1222, item = "Here's Xan", qty = 1 } } },
    } },
}

local function xanLair()
    if chainCompleted(bot.quest(2157)) then return true end
    print("ArchPaladin: running Xan's Lair quests")
    if not chainCompleted(bot.quest(1261)) then
        if not runQuestList(XAN_VOLCANO) then return false end
    end
    if not chainCompleted(bot.quest(1740)) then
        if not runQuestList(XAN_TOWN) then return false end
        leaveXanTown()
    end
    if not runQuestList(XAN_WARLIC) then return false end
    print("ArchPaladin: Xan's Lair complete")
    return true
end

local function waitForClass(name)
    local spent = 0
    while nameKey(bot.player.class) ~= nameKey(name) do
        if spent >= 10000 then return false end
        spent = spent + bot.wait(250)
    end
    return true
end

local function equipClass(name)
    if nameKey(bot.player.class) == nameKey(name) then return true end
    local called, err = pcall(bot.inventory.equip, name)
    if not called then
        print("ArchPaladin: could not equip " .. name .. ": " .. tostring(err))
        return false
    end
    if not waitForClass(name) then
        print("ArchPaladin: " .. name .. " did not become the equipped class")
        return false
    end
    return true
end

-- Class points to rank 10 at icestormunder, the loop Dragonslayer General
-- uses for its base class. Only for Warrior and Healer here.
local function rankUpClass(name)
    Shared.withdrawBank(name)
    if not bot.inventory.owns(name) then
        print("ArchPaladin: " .. name .. " is not owned")
        return false
    end
    if not equipClass(name) then return false end
    if (bot.player.cp or 0) >= RANK_10_CP then
        print("ArchPaladin: " .. name .. " is already rank 10")
        return true
    end
    print("ArchPaladin: ranking " .. name .. " to 10 ("
        .. tostring(bot.player.cp or 0) .. "/" .. RANK_10_CP .. ")")
    local arrived = bot.travel("icestormunder", "r2", "Top")
    if arrived == false then
        print("ArchPaladin: could not reach icestormunder")
        return false
    end
    bot.checkpoint()
    while (bot.player.cp or 0) < RANK_10_CP do
        if not bot.inArea("icestormunder") or bot.cell() ~= "r2" then
            bot.travel("icestormunder", "r2", "Top")
            bot.checkpoint()
        end
        local result = bot.kill(function() return true end, { timeout = 120000 })
        if result ~= "killed" then bot.wait(500) end
    end
    bot.checkpoint(nil)
    print("ArchPaladin: " .. name .. " reached rank 10")
    return true
end

-- Paladin.GetPaladin(false) for the member chain: Warrior and Healer from
-- the necropolis shop, both ranked, Good rank 5, then Paladin itself.
local function ensurePaladin()
    if bot.inventory.owns("Silver Paladin") or bot.inventory.owns("Paladin") then
        return true
    end
    print("ArchPaladin: unlocking Paladin for the member chain")
    for _, name in ipairs({ "Warrior", "Healer" }) do
        local ok, err = Shared.buyIfMissing(26, "necropolis", name)
        if not ok then
            print("ArchPaladin: could not buy " .. name .. ": " .. tostring(err))
            return false
        end
    end
    for _, name in ipairs({ "Warrior", "Healer" }) do
        if not rankUpClass(name) then return false end
    end
    if not Good.main(5) then
        print("ArchPaladin: Good reputation did not reach rank 5")
        return false
    end
    local ok, err = Shared.buyIfMissing(26, "necropolis", "Paladin")
    if not ok then
        print("ArchPaladin: could not buy Paladin: " .. tostring(err))
        return false
    end
    return true
end

local function buyFrom(shop, map, item)
    local before = bot.inventory.count(item)
    local called, bought, err = pcall(function()
        return bot.shop(shop, map):buy(item, 1)
    end)
    if not called then
        return false, "shop " .. shop .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(item, before + 1, { timeout = 5000 }) then
        return false, tostring(item) .. " did not arrive after buying it"
    end
    return true
end

local function sellAll(name)
    local held = bot.inventory.count(name)
    if held > 0 then pcall(bot.inventory.sell, name, held) end
end

-- The Scroll of Ethereal Slumber for 5469, the way ArchPaladin.cs gets it:
-- SpellCrafting rank 8, one Archmage Ink (from Mystic Shards at shop 549, or
-- bought with an Arcane Quill at shops 693/622), then quest 2347 turned in
-- for five scrolls.
local function buyQuillInk()
    if bot.inventory.count("Arcane Quill") < 1 then
        local ok, err = Voucher.buy("100k", 1)
        if not ok then return false, err end
        local before = bot.inventory.count(17391)
        local called, bought, buyErr = pcall(function()
            return bot.shop(693, "spellcraft"):buyId(17391, 1)
        end)
        if not called then
            return false, "shop 693 failed: " .. tostring(bought)
        end
        if not bought then return false, tostring(buyErr) end
        if not Shared.waitFor(17391, before + 1, { timeout = 5000 }) then
            return false, "Arcane Quill did not arrive after buying it"
        end
    end
    return buyFrom(622, "spellcraft", "Archmage Ink")
end

local function ensureScroll()
    if bot.inventory.count(SCROLL) >= 1 then return true end
    print("ArchPaladin: getting " .. SCROLL)
    local inkErr
    if bot.inventory.count("Archmage Ink") < 1 then
        if not Spellcrafting.main(8) then
            return false, "SpellCrafting reputation did not reach rank 8"
        end
        local ok, err
        if bot.inventory.count("Mystic Shards") >= 2 then
            ok, err = buyFrom(549, "spellcraft", "Archmage Ink")
        else
            ok, err = buyQuillInk()
        end
        if not ok then inkErr = err end
    end
    if bot.inventory.count("Archmage Ink") < 1 then
        local ok, err = Shared.huntMonster("underworld", "Skull Warrior",
            "Mystic Shards", 2)
        if not ok then return false, err end
        ok, err = buyFrom(549, "dragonrune", "Archmage Ink")
        if not ok then return false, err or inkErr end
    end
    local q, acceptErr = Shared.acceptQuest(SCROLL_QUEST, { skip_once = true })
    if not q then
        return false, "quest " .. SCROLL_QUEST .. " did not accept: "
            .. tostring(acceptErr)
    end
    local turned, turnErr = Shared.turnIn(q,
        { choice = q.rewardChoice(), register_rewards = true })
    if not turned then
        return false, "quest " .. SCROLL_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not Shared.waitFor(SCROLL, 1, { timeout = 5000 }) then
        return false, SCROLL .. " did not arrive after the turn-in"
    end
    sellAll("Archmage Ink")
    sellAll("Mystic Shards")
    return true
end

local function strongBase()
    return runQuest(5463, {
        { buy = { shop = 288, map = "temple", item = "Stone Paladin Armor" } },
        { run = function() return ensureGold(SEAL_GOLD, SEAL) end },
        { buy = { shop = SEAL_SHOP, map = SHOP_MAP, item = SEAL } },
    })
end

local function proofOfValor()
    return runQuest(5464, {
        { run = unlockMineCrafting },
        { run = farmUndeadEnergy },
        { run = updateBinkyDoor },
        { map = "doomvault", cell = "r5", pad = "Left", monster = "Binky",
            item = "Binky's Uni-horn", qty = 1 },
        { map = "banished", monster = "Desterrat Moya",
            item = "Desterrat Moya Tentacle", qty = 1 },
        { map = "dreadfight", cell = "Enter", pad = "Spawn",
            item = "Dreadhaven Helm", qty = 1 },
        { map = "doomkitten", monster = "DoomKitten", item = "DoomKitten Claw", qty = 1 },
        { map = "vordredboss", monster = "Vordred", item = "Vordred's Skull", qty = 1 },
    })
end

local function masteringArcane()
    return runQuest(5465, {
        { map = "xantown", cell = "r8", pad = "Left", monster = "Xan",
            item = "Pyromancer Artifact", qty = 1 },
        { run = leaveXanTown },
        { map = "dragonheart", monster = "Proto-Air Dracolich",
            item = "Zephyrus Manifesto", qty = 1 },
        { map = "northstar", monster = "Karok The Fallen",
            item = "Karok's Glaceran Gem", qty = 1 },
        { map = "thirdspell", monster = "Mana Phoenix", item = "Nightmare Kibble", qty = 200 },
        { map = "thunderfang", monster = "Lightning Ball", item = "Condensed Energy", qty = 1 },
        { map = "downward", monster = "Crystal Mana Construct",
            item = "Crystallized Mana Catalyst", qty = 1 },
        { map = "farm", monster = "Treeant", item = "Just the Perfect Stick", qty = 1 },
    })
end

local function fallen()
    return runQuest(5466, {
        { buy = { shop = 88, map = "castle", item = "Holy Hand Grenade" } },
        { map = "manor", monster = "Bird of Paradise", item = "Feather of Paradise", qty = 20 },
        { map = "doomwood", cell = "r6", pad = "Right",
            item = "Shoelace of a Fallen Paladin", qty = 77 },
        { map = "fotia", monster = "Amia the Cult Leader", item = "Eternity Flame", qty = 1 },
    })
end

local function commandment()
    return runQuest(5467, {
        { map = "brightfall", monster = "Painadin Overlord", item = "Skill Observed", qty = 1 },
        { map = "citadel", monster = "Grand Inquisitor", item = "Spirit of Vindication", qty = 1 },
        { map = "alliance", monster = "Good Lieutenant",
            item = "Radiant Blade Enhancement", qty = 1 },
    })
end

local function hymnOfLight()
    return runQuest(5468, {
        { map = "poisonforest", monster = "Xavier Lionfang", item = "Divine Elixir", qty = 1 },
        { map = "ultraalteon", cell = "r10", pad = "Left", monster = "Ultra Chaos Alteon",
            item = "Prayer of Salvation", qty = 1 },
        { map = "newfinale", monster = "Alliance Healer", item = "Acolyte's Braille", qty = 1 },
        { map = "skytower", monster = "Dove", item = "Innocence", qty = 25 },
    })
end

local function righteousSeal()
    local ok, err = runQuest(5469, {
        { run = xanLair },
        { map = "xancave", monster = "Shurpu Ring Guardian", item = "Fists of Fire", qty = 1 },
        { run = ensureScroll },
        { map = "onslaughttower", monster = "Golden Caster",
            item = "Holy Magic Attunement", qty = 1 },
        { map = "palace", monster = "Pettivox", item = "Ring of Mana Transposition", qty = 1 },
    })
    if not ok then return false, err end
    pcall(function() return bot.shop(549, "dragonrune"):open() end)
    sellAll(SCROLL)
    return true
end

local function sacredMagic()
    return runQuest(5470, {
        { map = "seraph", monster = "Adventus", item = "Sacred Tome", qty = 1 },
        { map = "marsh", monster = "Marsh Tree", item = "Paladaffodil", qty = 25 },
        { map = "wanders", cell = "r5", pad = "Left", monster = "Lotus Spider",
            item = "Spirit Lotus", qty = 25 },
        { map = "bloodtusk", monster = "Trollola Plant", item = "Radiant Magnolia", qty = 25 },
        { map = "gaiazor", monster = "Wisterrora", item = "Cyanoblossom", qty = 25 },
        { map = "gaiazor", monster = "Nevanna", item = "BrightOak Forest Sapling", qty = 1 },
        { map = "infernalspire", monster = "Malxas", item = "Forbidden Demon Seal", qty = 1 },
    })
end

local function aptitudeTest(id)
    return runQuest(id, {
        { map = "bosschallenge", monster = "Colossal Primarch",
            item = "Primarch's Hilt", qty = 1 },
        { run = function() return ensureGold(SEAL_GOLD, SEAL) end },
        { buy = { shop = SEAL_SHOP, map = SHOP_MAP, item = SEAL } },
        { map = "timevoid", monster = "Unending Avatar", item = "Condensed Mana", qty = 1 },
    })
end

local function buyClass()
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, SHOP_MAP):buyId(CLASS_ITEM)
    end)
    if not called then
        print("ArchPaladin: shop " .. SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("ArchPaladin: could not buy the class: " .. tostring(err))
        return false
    end
    local spent = 0
    while not bot.inventory.owns(CLASS_ITEM) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS_ITEM) then
        print("ArchPaladin: the class did not arrive after buying it")
        return false
    end
    return true
end

function M.main()
    if bot.inventory.owns(CLASS_ITEM) then
        print("ArchPaladin: already owned")
        return true
    end
    if not Good.main() then
        print("ArchPaladin: Good reputation did not reach rank 10")
        print("ArchPaladin: not acquired")
        return false
    end
    if not chainCompleted(bot.quest(5467)) then
        local stages
        if engine.player.upgraded then
            if not ensurePaladin() then
                print("ArchPaladin: not acquired")
                return false
            end
            stages = {}
            for offset = 1, 3 do
                local questId = bot.inventory.owns("Silver Paladin")
                    and (5474 + offset) or (5470 + offset)
                local stage = function() return runQuest(questId, {}) end
                stages[#stages + 1] = stage
            end
            stages[#stages + 1] = function()
                return aptitudeTest(bot.inventory.owns("Silver Paladin") and 5478 or 5474)
            end
        else
            stages = { strongBase, proofOfValor, masteringArcane, fallen }
        end
        for _, stage in ipairs(stages) do
            local ok, err = stage()
            if not ok then
                print("ArchPaladin: " .. tostring(err))
                print("ArchPaladin: not acquired")
                return false
            end
        end
    end
    local sharedStages = { commandment, hymnOfLight, righteousSeal, sacredMagic }
    for _, stage in ipairs(sharedStages) do
        local ok, err = stage()
        if not ok then
            print("ArchPaladin: " .. tostring(err))
            print("ArchPaladin: not acquired")
            return false
        end
    end
    if not buyClass() then
        print("ArchPaladin: not acquired")
        return false
    end
    print("ArchPaladin: acquired")
    return true
end

M.getAP = M.main

if IS_MAIN then
    M.main()
end

return M
