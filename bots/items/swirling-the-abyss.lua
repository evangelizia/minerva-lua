--- name: Swirling the Abyss
--- keywords: swirling the abyss, void soul of nulgath, sta, 7899, deathlord armet

-- Swirling the Abyss, ported from
-- Nation/Various/SwirlingTheAbyss.cs (STA): loop quest 7899
-- choosing the named reward (Void Soul of Nulgath, which
-- Prime Fiend's Evolve the Fiend Shard (9557) consumes) until
-- it lands. The Fiendshard story (7892-7898) runs first, the
-- way Skua runs Fiendshard_QuestlineP1 before the loop. Each
-- cycle prepays 10 Blood Gem, 3 Unidentified 13, 75 Tainted
-- Gem, 50 Dark Crystal Shard, 50 Gem of Nulgath and a member
-- Voucher of Nulgath. 7899 shares its slot value (387/16) with
-- 7898 and 7900, so the loop turn-ins run with
-- skipCompleted=false instead of trusting the slot.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "SwirlingTheAbyss"
local QUEST = 7899

local Shared = require("lib.shared")
local Class = require("lib.class")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Fiendshard = require("bots.story.nation.fiendshard")

local function matStep(item, quant)
    return function()
        return Supplies.ensureMaterial(item, quant, "Escherion")
    end
end

local function acquire(target)
    target = target or "Void Soul of Nulgath"
    if bot.inventory.owns(target) then
        print(LABEL .. ": already owned")
        return true
    end

    local called, result = pcall(function() return Fiendshard.main() end)
    if not called then
        return false, "Fiendshard story failed: " .. tostring(result)
    end
    if result == false then
        return false, "Fiendshard story did not complete"
    end

    bot.drop.add(target)
    while not bot.inventory.owns(target) do
        local ok, err = Class.runQuest(QUEST, {
            { run = matStep("Blood Gem of the Archfiend", 10) },
            { run = function() return Uni13.farmUni13(3) end },
            { run = matStep("Tainted Gem", 75) },
            { run = matStep("Dark Crystal Shard", 50) },
            { run = matStep("Gem of Nulgath", 50) },
            { run = matStep("Voucher of Nulgath", 1) },
        }, { choice = target, skipCompleted = false })
        if not ok then return false, err end
        if not bot.inventory.owns(target) then
            Shared.waitFor(target, 1, { timeout = 10000 })
        end
    end
    print(LABEL .. ": acquired")
    return true
end

M.getVoidSoulOfNulgath = function()
    return acquire("Void Soul of Nulgath")
end
M.acquire = acquire

function M.main()
    local ok, err = acquire()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
