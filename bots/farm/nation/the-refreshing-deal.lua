--- name: The Refreshing Deal
--- keywords: the refreshing deal, refreshing deal, refreshing, 4777, nation, nulgath, totem of nulgath, gem of nulgath, unidentified 3, unidentified 10, blood gem, supplies, wheel, crag, bamboozle
--- select[Reward]: Totem of Nulgath, Gem of Nulgath
--- input[Quantity]: number, 100
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- The Refreshing Deal (4777), ported from
-- refs/skua-scripts/Nation/Various/TheRefreshingDeal.cs and
-- CoreNation.Deal. Bamboozle's quest takes Unidentified 3 x1,
-- Unidentified 10 x30 and Blood Gem of the Archfiend x2 and pays one
-- choice: Totem of Nulgath x3 or Gem of Nulgath x20. It needs the Crag
-- & Bamboozle pet in the bag, the completed Dragonslayer Reward quest
-- (169) and a Purified Claymore of Destiny (548) in the bag.
--
-- The ingredients come from the Wheel of Chance path: Unidentified 3
-- and Unidentified 10 are rolled from Supplies to Spin the Wheel
-- (2857), spun through Supplies.spinFor, and Blood Gem of the Archfiend
-- is farmed with bots/farm/nation/blood-gem. Fights use the equipped
-- class.
--
-- M.farm(reward, quantity, opts) farms a reward in the bag; opts.boss is
-- a Relic of Chaos boss name. M.ingredientsReady() and M.tryTurnIn(reward)
-- let Supplies turn a deal in during its own wheel loop.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local BloodGem = require("bots.farm.nation.blood-gem")

local QUEST = 4777
local UNI3 = "Unidentified 3"
local UNI10 = "Unidentified 10"
local BLOOD = "Blood Gem of the Archfiend"
local UNI3_QTY = 1
local UNI10_QTY = 30
local BLOOD_QTY = 2

local CRAG_PET = "Crag & Bamboozle"
local CLAYMORE = "Purified Claymore of Destiny"
local CLAYMORE_QUEST = 548
local CLAYMORE_MIN_LEVEL = 15
local GOOD_RANK = 8
local DRAGONSLAYER_REWARD_QUEST = 169

local DRAGONSLAYER_STEPS = {
    { id = 165, item = "Dragonslayer Veteran Medal", qty = 8, monster = "Wyvern" },
    { id = 166, item = "Dragonslayer Sergeant Medal", qty = 8, monster = "Bronze Draconian" },
    { id = 167, item = "Dragonslayer Captain Medal", qty = 8, monster = "Dark Draconian" },
    { id = 168, item = "Dragonslayer Marshal Medal", qty = 1, monster = "Red Dragon" },
    { id = 169, item = "Wisp of Dragonspirit", qty = 12, monster = "Water Draconian" },
}

local REWARDS = {
    ["Totem of Nulgath"] = { item = "Totem of Nulgath", id = 5357,
        gain = 3, max = 100 },
    ["Gem of Nulgath"] = { item = "Gem of Nulgath", id = 6136,
        gain = 20, max = 1000 },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function rewardSpec(name)
    if REWARDS[name] then return REWARDS[name] end
    local wanted = tostring(name or ""):lower()
    for key, spec in pairs(REWARDS) do
        if key:lower() == wanted then return spec end
    end
    return nil
end

local function ensureInBag(item, qty)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    Shared.ensureBag(item, qty)
    if bot.inventory.count(item) >= qty then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(item)
        if not ok then
            return false, "could not unequip " .. item .. ": " .. tostring(err)
        end
        local spent = 0
        while bot.inventory.count(item) < qty and spent < 5000 do
            spent = spent + bot.wait(100)
        end
    end
    if bot.inventory.count(item) >= qty then return true end
    return false, "only " .. bot.inventory.count(item) .. "/" .. qty .. " "
        .. item .. " in the bag"
end

local function ensureQuest(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. id .. " did not load: " .. tostring(why)
    end
    return q
end

local function waitForReward(item, expected, timeout)
    local spent = 0
    timeout = timeout or 10000
    while bot.inventory.count(item) < expected do
        if bot.drop and bot.drop.pickup then bot.drop.pickup({ item }) end
        if spent >= timeout then return false end
        spent = spent + bot.wait(100)
    end
    return true
end

local function ensureCragPet()
    if ensureInBag(CRAG_PET, 1) then return true end
    if bot.inventory.count(CRAG_PET, "house") > 0 then
        return false, "move " .. CRAG_PET
            .. " from house storage to your bag"
    end
    return false, CRAG_PET .. " pet required"
end

local function ensureDragonslayerReward()
    local q, err = ensureQuest(DRAGONSLAYER_REWARD_QUEST)
    if not q then return false, err end
    if q.isCompleted() then return true end
    print("The Refreshing Deal: completing Dragonslayer Reward "
        .. DRAGONSLAYER_REWARD_QUEST)
    for _, step in ipairs(DRAGONSLAYER_STEPS) do
        local ok, stepErr = Shared.completeQuest(step.id, "lair", {
            { item = step.item, qty = step.qty, monster = step.monster },
        }, { wait_chain = true })
        if not ok then
            return false, "Dragonslayer quest " .. step.id
                .. " failed: " .. tostring(stepErr)
        end
    end
    q = bot.quest(DRAGONSLAYER_REWARD_QUEST)
    if not q.isCompleted() and not Shared.chainCompleted(q) then
        return false, "Dragonslayer Reward did not complete"
    end
    return true
end

local function ensureClaymore()
    if ensureInBag(CLAYMORE, 1) then return true end
    if bot.inventory.count(CLAYMORE, "house") > 0 then
        return false, "move " .. CLAYMORE
            .. " from house storage to your bag"
    end
    local level = tonumber(engine.player.level) or 0
    if level < CLAYMORE_MIN_LEVEL then
        return false, CLAYMORE .. " needs level " .. CLAYMORE_MIN_LEVEL
            .. " (at level " .. level .. ")"
    end
    local good = bot.faction("Good")
    if not good or (good.rank or 0) < GOOD_RANK then
        print("The Refreshing Deal: farming Good rank " .. GOOD_RANK
            .. " for " .. CLAYMORE)
        local Good = require("bots.rep.good")
        if not Good.main(GOOD_RANK) then
            return false, "Good rank " .. GOOD_RANK .. " farm failed"
        end
    end
    print("The Refreshing Deal: acquiring " .. CLAYMORE)
    local q, qErr = ensureQuest(CLAYMORE_QUEST)
    if not q then return false, qErr end
    local accepted, acceptErr = Shared.acceptQuest(CLAYMORE_QUEST)
    if not accepted then
        return false, "quest " .. CLAYMORE_QUEST .. " did not accept: "
            .. tostring(acceptErr)
    end
    local hunted, huntErr = Shared.huntMonster("battleundera",
        "Undead Berserker", "Warrior Claymore Blade", 1,
        { timeout = false, quest = accepted })
    if not hunted then
        return false, "Warrior Claymore Blade hunt failed: "
            .. tostring(huntErr)
    end
    local before = bot.inventory.count(CLAYMORE)
    local turned, turnErr = Shared.turnIn(accepted, {
        register_rewards = true, wait_rewards = false,
    })
    if not turned then
        return false, "quest " .. CLAYMORE_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not waitForReward(CLAYMORE, before + 1) then
        return false, CLAYMORE .. " did not arrive after quest "
            .. CLAYMORE_QUEST
    end
    return true
end

function M.ensurePrereqs()
    local petOk, petErr = ensureCragPet()
    if not petOk then return false, petErr end
    local dragonOk, dragonErr = ensureDragonslayerReward()
    if not dragonOk then return false, dragonErr end
    local claymoreOk, claymoreErr = ensureClaymore()
    if not claymoreOk then return false, claymoreErr end
    return true
end

function M.usable()
    return bot.inventory.count(CRAG_PET) > 0
        or bot.inventory.count(CRAG_PET, "bank") > 0
        or bot.inventory.count(CRAG_PET, "equipped") > 0
end

function M.reward(name)
    return rewardSpec(name)
end

function M.ingredientsReady()
    return bot.inventory.count(UNI3) >= UNI3_QTY
        and bot.inventory.count(UNI10) >= UNI10_QTY
        and bot.inventory.count(BLOOD) >= BLOOD_QTY
end

local function ensureIngredients(boss)
    if ensureInBag(UNI3, UNI3_QTY) then
        -- already held
    else
        print("The Refreshing Deal: spinning Supplies for " .. UNI3)
        local ok, err = Supplies.spinFor(UNI3, UNI3_QTY, boss)
        if not ok then
            return false, UNI3 .. " spin failed: " .. tostring(err)
        end
    end
    if ensureInBag(UNI10, UNI10_QTY) then
        -- already held
    else
        print("The Refreshing Deal: spinning Supplies for " .. UNI10
            .. " x" .. UNI10_QTY)
        local ok, err = Supplies.spinFor(UNI10, UNI10_QTY, boss)
        if not ok then
            return false, UNI10 .. " spin failed: " .. tostring(err)
        end
    end
    if not ensureInBag(BLOOD, BLOOD_QTY) then
        print("The Refreshing Deal: farming " .. BLOOD_QTY .. " " .. BLOOD)
        local ok, err = BloodGem.farm(BLOOD_QTY, { boss = boss })
        if not ok then
            return false, BLOOD .. " farm failed: " .. tostring(err)
        end
    end
    for _, need in ipairs({
        { UNI3, UNI3_QTY },
        { UNI10, UNI10_QTY },
        { BLOOD, BLOOD_QTY },
    }) do
        local ok, err = ensureInBag(need[1], need[2])
        if not ok then return false, err end
    end
    return true
end
M.ensureIngredients = ensureIngredients

function M.tryTurnIn(item, opts)
    opts = opts or {}
    local spec = rewardSpec(item)
    if not spec then
        return false, "not a The Refreshing Deal reward: " .. tostring(item)
    end
    local have = bot.inventory.count(spec.item)
    if have >= spec.max then return true end
    if not M.ingredientsReady() then
        return false, "ingredients not ready (" .. UNI3 .. " "
            .. bot.inventory.count(UNI3) .. "/" .. UNI3_QTY .. ", "
            .. UNI10 .. " " .. bot.inventory.count(UNI10) .. "/"
            .. UNI10_QTY .. ", " .. BLOOD .. " "
            .. bot.inventory.count(BLOOD) .. "/" .. BLOOD_QTY .. ")"
    end
    local q, err = ensureQuest(QUEST)
    if not q then return false, err end
    if not q.isAccepted() then
        local accepted, acceptErr = q.accept()
        if not accepted then
            return false, "quest " .. QUEST .. " did not accept: "
                .. tostring(acceptErr)
        end
    end
    local before = have
    local turned, turnErr = Shared.turnIn(q, {
        choice = spec.item,
        wait_rewards = false,
        register_rewards = true,
    })
    if not turned then
        return false, "quest " .. QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    local expected = before + spec.gain
    if expected > spec.max then expected = spec.max end
    if not waitForReward(spec.item, expected) then
        return false, spec.item .. " did not arrive after quest " .. QUEST
    end
    return true
end

function M.farm(item, quantity, opts)
    opts = opts or {}
    local spec = rewardSpec(item)
    if not spec then
        return false, "not a The Refreshing Deal reward: " .. tostring(item)
    end
    quantity = math.floor(tonumber(quantity) or spec.max)
    if quantity < 1 then quantity = 1 end
    if quantity > spec.max then quantity = spec.max end
    if bot.inventory.count(spec.item) >= quantity then return true end
    local boss = opts.boss or "Escherion"
    local prereqOk, prereqErr = M.ensurePrereqs()
    if not prereqOk then return false, prereqErr end
    bot.drop.add({ spec.item, UNI3, UNI10, BLOOD })
    print("The Refreshing Deal: farming " .. spec.item .. " to " .. quantity
        .. " (holding " .. bot.inventory.count(spec.item) .. ")")
    while bot.inventory.count(spec.item) < quantity do
        local ingredientsOk, ingredientsErr = ensureIngredients(boss)
        if not ingredientsOk then return false, ingredientsErr end
        local turned, turnErr = M.tryTurnIn(item)
        if not turned then return false, turnErr end
        print("The Refreshing Deal: " .. spec.item .. " "
            .. bot.inventory.count(spec.item) .. "/" .. quantity)
        bot.wait(250)
    end
    return true
end

function M.main()
    local reward = input("Reward", "Totem of Nulgath")
    local quantity = math.floor(tonumber(input("Quantity", "100")) or 100)
    local boss = input("Relic of Chaos boss", "Escherion")
    local ok, err = M.farm(reward, quantity, { boss = boss })
    if not ok then
        print("The Refreshing Deal: " .. tostring(err))
        return false
    end
    print("The Refreshing Deal: done")
    return true
end

if IS_MAIN then
    M.main()
end

return M
