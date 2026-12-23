--- name: Wind Realm
--- keywords: story, dragonplane, wind realm, air realm, a weak wind, an ounce of prevention, this is a breeze, chime time, cellot, x'dir

-- Wind Realm (member), ported from EtherStormWastes.Wind
-- in refs/skua-scripts: quests 1404-1411 (chain slot 56,
-- values 21-28) in wind, ending at Meet me in the Fire Plane.
-- Weakens Cellot, the Air Prime, and takes her Dracoscintilla
-- Aura. Items, quantities and map nodes come from the quest
-- definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Water = require("bots.story.dragonplane.02-water")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 1404, steps = {
        { map = "wind", monster = "Wind Elemental",
            item = "Wind Elemental Destroyed", qty = 8 },
        { map = "wind", monster = "Living Air",
            item = "Living Air Destroyed", qty = 8 },
    } },
    { id = 1405, steps = {
        collectStep("wind", {
            { send = 695, item = "Gust Of Wind", qty = 5 },
        }),
    } },
    { id = 1406, steps = {
        { map = "wind", monster = "Living Air",
            item = "Air Core", qty = 6 },
    } },
    { id = 1407, steps = {
        collectStep("wind", {
            { send = 692, item = "Chime Placed", qty = 6 },
        }),
    } },
    { id = 1408, steps = {
        { map = "wind", monster = "Cellot",
            item = "Dracoscintilla Aura", qty = 1 },
    } },
    { id = 1409, steps = {
        collectStep("dragonplane", {
            { send = 688, item = "X'Dir Found", qty = 1 },
        }),
    } },
    { id = 1410, steps = {
        collectStep("dragonplane", {
            { send = 687, item = "Attuning Torch Placed", qty = 6 },
        }),
    } },
    { id = 1411, steps = {
        collectStep("fire", {
            { send = 688, item = "X'Dir Found", qty = 1 },
        }),
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1411)) then
        print("WindRealm: already complete")
        return true
    end
    if not engine.player.upgraded then
        print("WindRealm: member only, skipped")
        return true
    end
    if not Water.main() then
        print("WindRealm: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("WindRealm: " .. tostring(err))
            print("WindRealm: not complete")
            return false
        end
    end
    print("WindRealm: complete")
    return true
end

M.wind = M.main

if IS_MAIN then
    M.main()
end

return M
