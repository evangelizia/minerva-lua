-- minecrafting.lua: the mine-crafting unlock (quests 2066-2084) and
-- the Mine Crafting (2091) and Hard Core Metals (2098) dailies,
-- ported from CoreBLOD.UnlockMineCrafting and CoreDailies.
--
--   local MineCrafting = require("lib.minecrafting")
--   MineCrafting.unlock()             -- true, or false and why
--   MineCrafting.farmSpiritOrbs(qty)  -- via the 2082/2083 turn-ins
--   MineCrafting.ensure(metal, qty)   -- Mine Crafting daily; false
--                                     -- with a third value of true
--                                     -- when the daily is spent today
--   MineCrafting.ensureHardCore(metal, qty)
--                                   -- Hard Core Metals (members,
--                                   -- quest 2090 unlocked first)
--
-- The unlock buys the Blinding Light of Destiny Handle and the
-- Bonegrinder Medal from the DoomWood shop (276), runs Essential
-- Essences (2082) and Bust some Dust (2083), whose Spirit Orb
-- reward (one of x5/x10/x15/x20) is granted at random, so there
-- is no reward choice to pick, then A Loyal Follower (2084) with
-- 100 Spirit Orbs and a Celestial Compass. Spirit Orbs come from
-- repeated 2082/2083 turn-ins in battleunderb instead of Skua's
-- SoulSearching boss loop, the way the ArchPaladin and Pink Blade
-- ports farmed them.
--
-- The daily turns in 30 Raw Ore for one chosen metal (Barium pays
-- one per turn-in, cross-checked on the wiki's Barium page; the Axe
-- of the Prospector drops from Balboa in stalagbite and is kept).
-- A turn-in spends the day's daily, so ensure stops capped instead
-- of guessing: rerunning tomorrow resumes from the bag and bank.
-- Skua's daily check and metal-by-id reward picks map to the
-- quest's own completion state and a reward choice by name.

local Shared = require("lib.shared")
local Class = require("lib.class")

local M = {}

local SPIRIT_ORB = "Spirit Orb"
local UNLOCK_ORBS = 100
local DAILY_QUEST = 2091
local DAILY_MAP = "stalagbite"
local DAILY_MONSTER = "Balboa"
local AXE = "Axe of the Prospector"
local RAW_ORE = "Raw Ore"
local RAW_ORE_QTY = 30

local ORB_QUESTS = {
    { id = 2082, item = "Undead Essence", qty = 25 },
    { id = 2083, item = "Bone Dust", qty = 40 },
}

local function buyQuestItem(shop, map, item)
    if bot.inventory.count(item) >= 1 then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(item)
        if not ok then return false, err end
        local spent = 0
        while bot.inventory.count(item, "equipped") > 0 and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        if bot.inventory.count(item, "equipped") > 0 then
            return false, tostring(item) .. " is still equipped"
        end
    end
    if Shared.ensureBag(item, 1) then return true end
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

function M.farmSpiritOrbs(qty)
    if bot.inventory.count(SPIRIT_ORB) >= qty then return true end
    bot.drop.add({ SPIRIT_ORB, "Undead Essence", "Bone Dust" })
    print("MineCrafting: farming " .. qty .. " Spirit Orb (holding "
        .. bot.inventory.count(SPIRIT_ORB) .. ")")
    while bot.inventory.count(SPIRIT_ORB) < qty do
        for _, need in ipairs(ORB_QUESTS) do
            if bot.inventory.count(SPIRIT_ORB) >= qty then break end
            local q, acceptErr = Shared.acceptQuest(need.id)
            if not q then
                return false, "quest " .. need.id .. " did not accept: "
                    .. tostring(acceptErr)
            end
            if bot.inventory.count(need.item) < need.qty then
                print("MineCrafting: hunting " .. need.item .. " to "
                    .. need.qty .. " in battleunderb (quest " .. need.id .. ")")
                -- Placement-based hunt: warriors are not pinned to the
                -- Enter cell, and the quest stall guard stops a dry
                -- hunt instead of waiting in an empty cell forever.
                local ok, err = Shared.huntMonster("battleunderb",
                    "Skeleton Warrior", need.item, need.qty,
                    { timeout = false, quest = q })
                if not ok then return false, err end
            end
            local before = bot.inventory.count(SPIRIT_ORB)
            -- No choice: 2082/2083 grant Spirit Orbs at random.
            local turned, turnErr = Shared.turnIn(q, {
                register_rewards = true,
                wait_rewards = false,
            })
            if not turned then
                return false, "quest " .. need.id .. " turn-in failed: "
                    .. tostring(turnErr)
            end
            if not Shared.waitFor(SPIRIT_ORB, before + 1, { timeout = 10000 }) then
                return false, "Spirit Orb did not arrive after quest "
                    .. need.id .. " turn-in"
            end
            print("MineCrafting: Spirit Orb "
                .. bot.inventory.count(SPIRIT_ORB) .. "/" .. qty)
        end
    end
    return true
end

-- CoreBLOD.UnlockMineCrafting: handle and medal from the doomwood
-- shop, the two essence/dust quests, then 100 Spirit Orbs and a
-- Celestial Compass for A Loyal Follower (2084).
function M.unlock()
    if Shared.chainCompleted(bot.quest(2084)) then return true end
    print("MineCrafting: unlocking mine-crafting (2066-2084)")
    local chain = {
        { id = 2066, steps = {
            { run = function()
                return buyQuestItem(276, "doomwood",
                    "Blinding Light of Destiny Handle")
            end },
        } },
        { id = 2067, steps = {
            { run = function()
                return buyQuestItem(276, "doomwood", "Bonegrinder Medal")
            end },
        } },
        { id = 2082, steps = {
            { map = "battleunderb", monster = "Skeleton Warrior",
                item = "Undead Essence", qty = 25 },
        } },
        { id = 2083, steps = {
            { map = "battleunderb", monster = "Skeleton Warrior",
                item = "Bone Dust", qty = 40 },
        } },
        { id = 2084, steps = {
            { run = function() return M.farmSpiritOrbs(UNLOCK_ORBS) end },
            { map = "timevoid", monster = "Ephemerite",
                item = "Celestial Compass", qty = 1 },
        } },
    }
    for _, entry in ipairs(chain) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then return false, err end
    end
    return true
end

local function capped(questId, label, metal, qty)
    return false, label .. " daily " .. questId
        .. " is already done today (" .. bot.inventory.count(metal)
        .. "/" .. qty .. " " .. tostring(metal) .. ")", true
end

local function dailySpent(q, err)
    if q.status() == "completed" then return true end
    local text = tostring(err):lower()
    return text:find("already completed", 1, true) ~= nil
        or text:find("today", 1, true) ~= nil
        or text:find("tomorrow", 1, true) ~= nil
        or text:find("once a day", 1, true) ~= nil
        or text:find("missing badge", 1, true) ~= nil
        or text:find("daily", 1, true) ~= nil
end

-- The shared stalagbite daily loop (2091 Mine Crafting and 2098
-- Hard Core Metals are the same shape in Skua): turn in 30 Raw Ore
-- for one chosen metal until qty is held or the day is spent.
local function runDaily(questId, label, metal, qty)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. questId .. " did not load: "
            .. tostring(why)
    end

    while bot.inventory.count(metal) < qty do
        -- The client's daily badge is the availability check; a cached
        -- completed status can outlive the daily reset in a long-lived
        -- session, while the badge follows the server's reset.
        if q.isDailyComplete and q.isDailyComplete() then
            return capped(questId, label, metal, qty)
        end
        local accepted, acceptErr = q.accept()
        if not accepted then
            if dailySpent(q, acceptErr) then
                return capped(questId, label, metal, qty)
            end
            return false, label .. " daily did not accept: "
                .. tostring(acceptErr)
        end
        print("MineCrafting: running daily " .. questId
            .. " for " .. tostring(metal)
            .. " (" .. bot.inventory.count(metal) .. "/" .. qty .. ")")

        if not Shared.ensureBag(AXE, 1) then
            bot.drop.add(AXE)
            local hunted, huntErr = Shared.huntMonster(DAILY_MAP,
                DAILY_MONSTER, AXE, 1, { timeout = false })
            if not hunted then
                return false, "Axe of the Prospector hunt: "
                    .. tostring(huntErr)
            end
        end

        bot.drop.add(RAW_ORE)
        local ore, oreErr = Shared.huntMonster(DAILY_MAP, DAILY_MONSTER,
            RAW_ORE, RAW_ORE_QTY, { quest = q, timeout = false })
        if not ore then
            return false, "Raw Ore hunt: " .. tostring(oreErr)
        end

        local before = bot.inventory.count(metal)
        local turned, turnErr = Shared.turnIn(q, { choice = metal })
        if not turned then
            -- A manual turn-in in the client dialog (even picking the
            -- wrong metal) spends the day mid-run: the server then
            -- refuses ours, but the daily is done either way. Stop
            -- capped like the accept path instead of failing the
            -- whole acquire on the refusal wording.
            if dailySpent(q, turnErr) then
                return capped(questId, label, metal, qty)
            end
            return false, label .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if not Shared.waitFor(metal, before + 1, { timeout = 5000 }) then
            return false, tostring(metal)
                .. " did not arrive after the daily turn-in"
        end
        print("MineCrafting: " .. tostring(metal) .. " "
            .. bot.inventory.count(metal) .. "/" .. qty)
    end
    return true
end

-- CoreDailies.MineCrafting for one metal: turn the daily in until
-- qty is held (bag, bank first) or the day's turn-in is spent.
function M.ensure(metal, qty)
    qty = qty or 1
    if Shared.ensureBag(metal, qty) then return true end

    local unlocked, unlockErr = M.unlock()
    if not unlocked then return false, unlockErr end

    return runDaily(DAILY_QUEST, "Mine Crafting", metal, qty)
end

local HARD_CORE_QUEST = 2098
local HARD_CORE_UNLOCK_QUEST = 2090

-- CoreDailies.HardCoreMetals for one metal: members only, and the
-- quest 2090 unlock first. Same capped stop as Mine Crafting.
function M.ensureHardCore(metal, qty)
    qty = qty or 1
    if Shared.ensureBag(metal, qty) then return true end
    if not engine.player.upgraded then
        return false, "Hard Core Metals is members only"
    end
    if not Shared.chainCompleted(bot.quest(HARD_CORE_UNLOCK_QUEST)) then
        return false, "Hard Core Metals needs quest "
            .. HARD_CORE_UNLOCK_QUEST .. " completed first"
    end
    return runDaily(HARD_CORE_QUEST, "Hard Core Metals", metal, qty)
end

M.farm = M.ensure

return M
