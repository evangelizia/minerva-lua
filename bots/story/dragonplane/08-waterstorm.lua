--- name: WaterStorm
--- keywords: story, etherstorm wastes, waterstorm, water storm, dilution solution, frogdrake, bubbly, fishwings, deep dweller, marsh lurker

-- WaterStorm, ported from EtherStormWastes.WaterStorm in
-- refs/skua-scripts: quests 1616-1622 (chain slot 61, values
-- 15-21) in waterstorm. Items, quantities and map nodes come
-- from the quest definitions; Aqua Vitae is 15 by the
-- definition, where Skua hunts 12. The washed-up quest clicks
-- two different nodes, so it sends both until every found
-- item lands.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local AirStorm = require("bots.story.dragonplane.07-airstorm")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local function collectSendsStep(map, sends, items)
    return { run = function()
        return Shared.collectSends(map, sends, items, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 1616, steps = {
        collectSendsStep("waterstorm", { 840, 841 }, {
            { item = "Water Temple Found!", qty = 1 },
            { item = "Ominous Feeling of Foreboding", qty = 1 },
        }),
    } },
    { id = 1617, steps = {
        { map = "waterstorm", monster = "Marsh Lurker",
            item = "Marsh Lurker Blood", qty = 12 },
    } },
    { id = 1618, steps = {
        collectStep("waterstorm", {
            { send = 842, item = "Crystallized Frogdrake Flame", qty = 13 },
        }),
    } },
    { id = 1619, steps = {
        collectStep("waterstorm", {
            { send = 843, item = "Bubbles of Water Magic", qty = 10 },
        }),
        { map = "waterstorm", monster = "Living Water",
            item = "Aqua Vitae", qty = 15 },
        { map = "waterstorm", monster = "Living Water",
            item = "Water Bubble Burst", qty = 10 },
    } },
    { id = 1620, steps = {
        { map = "waterstorm", monster = "Fishwing",
            item = "Vial of Fishwing Venom", qty = 1 },
        { map = "waterstorm", monster = "Fishwing",
            item = "Fish Wings", qty = 12 },
    } },
    { id = 1621, steps = {
        collectStep("waterstorm", {
            { send = 844, item = "Ocean Spirit Acquired", qty = 3 },
        }),
        { map = "waterstorm", monster = "Fishman Soldier",
            item = "Shining Fishman Trident", qty = 1 },
        { map = "waterstorm", monster = "Marsh Lurker",
            item = "Marsh Tribal Totem", qty = 1 },
        { map = "waterstorm", monster = "Frogdrake",
            item = "Powdered Drake's Horn", qty = 1 },
    } },
    { id = 1622, steps = {
        { map = "waterstorm", monster = "Deep Dweller",
            item = "Deep Dweller Decompressed", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1622)) then
        print("WaterStorm: already complete")
        return true
    end
    if not AirStorm.main() then
        print("WaterStorm: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("WaterStorm: " .. tostring(err))
            print("WaterStorm: not complete")
            return false
        end
    end
    print("WaterStorm: complete")
    return true
end

M.waterStorm = M.main

if IS_MAIN then
    M.main()
end

return M
