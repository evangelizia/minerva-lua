--- name: Water Realm
--- keywords: story, dragonplane, water realm, weaken the bonds, udaroth is ready, a loophole, flipping the script, udaroth, x'dir

-- Water Realm (member), ported from EtherStormWastes.Water
-- in refs/skua-scripts: quests 1396-1403 (chain slot 56,
-- values 13-20) in water, ending at Meet me in the Air Realm.
-- Weakens Udaroth, the Water Prime, and takes her
-- Dracoscintilla Aqua. Items, quantities and map nodes come
-- from the quest definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local DragonPlane = require("bots.story.dragonplane.01-dragonplane")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 1396, steps = {
        { map = "water", monster = "Water Elemental",
            item = "Water Elemental Destroyed", qty = 5 },
        { map = "water", monster = "Living Water",
            item = "Living Water Destroyed", qty = 5 },
    } },
    { id = 1397, steps = {
        collectStep("water", {
            { send = 690, item = "Rune Collected", qty = 6 },
        }),
    } },
    { id = 1398, steps = {
        { map = "water", monster = "Living Water",
            item = "Water Soul", qty = 15 },
    } },
    { id = 1399, steps = {
        collectStep("water", {
            { send = 691, item = "Rune Replaced", qty = 6 },
        }),
    } },
    { id = 1400, steps = {
        { map = "water", monster = "Udaroth",
            item = "Dracoscintilla Aqua", qty = 1 },
    } },
    { id = 1401, steps = {
        collectStep("dragonplane", {
            { send = 688, item = "X'Dir Found", qty = 1 },
        }),
    } },
    { id = 1402, steps = {
        collectStep("dragonplane", {
            { send = 687, item = "Attuning Torch Placed", qty = 6 },
        }),
    } },
    { id = 1403, steps = {
        collectStep("wind", {
            { send = 688, item = "X'Dir Found", qty = 1 },
        }),
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1403)) then
        print("WaterRealm: already complete")
        return true
    end
    if not engine.player.upgraded then
        print("WaterRealm: member only, skipped")
        return true
    end
    if not DragonPlane.main() then
        print("WaterRealm: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("WaterRealm: " .. tostring(err))
            print("WaterRealm: not complete")
            return false
        end
    end
    print("WaterRealm: complete")
    return true
end

M.water = M.main

if IS_MAIN then
    M.main()
end

return M
