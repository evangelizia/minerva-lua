--- name: AirStorm
--- keywords: story, etherstorm wastes, airstorm, air storm, fresh breath of life, sacred space, magic every-air, space between, burning question, energy tornado

-- AirStorm, ported from EtherStormWastes.AirStorm in
-- refs/skua-scripts: quests 1571-1577 (chain slot 61, values
-- 8-14) in airstorm, with one firestorm side trip for the Fire
-- Blossom petals. Items, quantities and map nodes come from
-- the quest definitions; the petals are 6 by the definition,
-- where Skua sends the node 12 times.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local FireStorm = require("bots.story.dragonplane.06-firestorm")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 1571, steps = {
        { map = "airstorm", monster = "Living Air",
            item = "Breath of Life", qty = 10 },
    } },
    { id = 1572, steps = {
        collectStep("airstorm", {
            { send = 827, item = "Altar Found", qty = 1 },
        }),
    } },
    { id = 1573, steps = {
        collectStep("airstorm", {
            { send = 823, item = "Sacred Space", qty = 10 },
        }),
    } },
    { id = 1574, steps = {
        { map = "airstorm", monster = "KingCrystal",
            item = "Trapped Air Spirit", qty = 1 },
        { map = "airstorm", monster = "Air Crystal",
            item = "Airy Aether Released", qty = 12 },
    } },
    { id = 1575, steps = {
        collectStep("firestorm", {
            { send = 824, item = "Fire Blossom Petal", qty = 6 },
        }),
        { map = "firestorm", monster = "Sulfur Imp",
            item = "Caustic Pollen", qty = 8 },
    } },
    { id = 1576, steps = {
        { map = "airstorm", monster = "Energy Tornado",
            item = "The Space Between", qty = 1 },
    } },
    { id = 1577, steps = {
        collectStep("firestorm", {
            { send = 825, item = "Answer Not Found", qty = 1 },
        }),
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1577)) then
        print("AirStorm: already complete")
        return true
    end
    if not FireStorm.main() then
        print("AirStorm: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("AirStorm: " .. tostring(err))
            print("AirStorm: not complete")
            return false
        end
    end
    print("AirStorm: complete")
    return true
end

M.airStorm = M.main

if IS_MAIN then
    M.main()
end

return M
