--- name: Fiendshard
--- keywords: fiendshard, fiend shard, story, nation, nulgath, dirtlicker

-- Fiendshard, ported from Story/Nation/Fiendshard.cs: quests
-- 7892-7898 (chain slot 387, values 10-16) in fiendshard, ending
-- at Destroy the Fiend Shard (7898). Runs Originul first and
-- makes sure Tercessuinotlim is unlocked (Skua logs that the
-- portal quest is required even though it is not stated, and
-- joins tercessuinotlim before the quests). Items, quantities
-- and map nodes come from the quest definitions. Skua jumps
-- back to Enter/Spawn after Dirtlicker (7897) and before turning
-- in Destroy the Fiend Shard (7898); the afterTurnIn steps do
-- the same here. Skua's EquipClass(Farm/Solo) swaps are not
-- ported, as in the other saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Originul = require("bots.story.nation.originul")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local function leaveToSpawn()
    bot.travel("fiendshard", "Enter", "Spawn")
    return true
end

local QUESTS = {
    { id = 7892, steps = {
        { map = "fiendshard", cell = "r2", pad = "Left", monster = "Rogue Fiend",
            item = "Rogue Fiends Defeated", qty = 4 },
        collectStep("fiendshard", {
            { send = 7983, item = "Area Scouted", qty = 1 },
        }),
    } },
    { id = 7893, steps = {
        { map = "fiendshard", cell = "r2", pad = "Left", monster = "Rogue Fiend",
            item = "Fiends Interrogated", qty = 3 },
    } },
    { id = 7894, steps = {
        { map = "fiendshard", cell = "r2", pad = "Left", monster = "Rogue Fiend",
            item = "Key Fragments Located", qty = 4 },
    } },
    { id = 7895, steps = {
        { map = "fiendshard", cell = "r2", pad = "Left", monster = "Rogue Fiend",
            item = "Rogue Fiend Defeated", qty = 5 },
        { map = "fiendshard", cell = "r5", pad = "Left", monster = "Paladin Fiend",
            item = "Paladin Fiend Defeated", qty = 5 },
        { map = "fiendshard", monster = "Void Knight",
            item = "Void Knight Defeated", qty = 3 },
        collectStep("fiendshard", {
            { send = 7984, item = "Door Unlocked", qty = 1 },
        }),
    } },
    { id = 7896, steps = {
        { map = "fiendshard", monster = "Paladin Fiend",
            item = "Dirtlicker's Guards Defeated", qty = 6 },
    } },
    { id = 7897, steps = {
        { map = "fiendshard", monster = "Dirtlicker",
            item = "Dirtlicker Defeated", qty = 1 },
        { map = "fiendshard", monster = "Fiend Shard",
            item = "Dirtlicker's Fiend Shard Shattered", qty = 5 },
    }, opts = { afterTurnIn = leaveToSpawn } },
    { id = 7898, steps = {
        { map = "fiendshard", cell = "r9", pad = "Left", monster = "Paladin Fiend",
            item = "Fiends Fended Off", qty = 15 },
        { map = "fiendshard", cell = "r9", pad = "Left", monster = "Fiend Shard",
            item = "Nulgath's Fiend Shard Destroyed", qty = 1 },
    }, opts = { afterTurnIn = leaveToSpawn } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(7898)) then
        print("Fiendshard: already complete")
        return true
    end
    if not Originul.main() then
        print("Fiendshard: not complete")
        return false
    end
    if not Tercessuinotlim.ensureUnlocked() then
        print("Fiendshard: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("Fiendshard: " .. tostring(err))
            print("Fiendshard: not complete")
            return false
        end
    end
    print("Fiendshard: complete")
    return true
end

M.fiendshard = M.main

if IS_MAIN then
    M.main()
end

return M
