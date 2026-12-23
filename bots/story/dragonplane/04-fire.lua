--- name: Fire Realm
--- keywords: story, dragonplane, fire realm, fire plane, putting out fires, at a loss, backburner, open fire, zellare, x'dir

-- Fire Realm (member), ported from EtherStormWastes.Fire
-- in refs/skua-scripts: quests 1412-1417 (chain slot 56,
-- values 29-34) in fire, ending at Meet me in the DragonPlane.
-- Weakens Zellare, the Fire Prime, and takes his
-- Dracoscintilla Ignis. Items, quantities and map nodes come
-- from the quest definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Wind = require("bots.story.dragonplane.03-wind")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 1412, steps = {
        { map = "fire", monster = "Fire Elemental",
            item = "Fire Elemental Destroyed", qty = 10 },
        { map = "fire", monster = "Living Fire",
            item = "Living Fire Destroyed", qty = 10 },
    } },
    { id = 1413, steps = {
        collectStep("fire", {
            { send = 693, item = "Ember Found", qty = 6 },
        }),
    } },
    { id = 1414, steps = {
        { map = "fire", monster = "Living Fire",
            item = "Burning Crux", qty = 8 },
    } },
    { id = 1415, steps = {
        collectStep("fire", {
            { send = 694, item = "Controlled Burn Placed", qty = 8 },
        }),
    } },
    { id = 1416, steps = {
        { map = "fire", monster = "Zellare",
            item = "Dracoscintilla Ignis", qty = 1 },
    } },
    { id = 1417, steps = {
        collectStep("dragonplane", {
            { send = 688, item = "X'Dir Found", qty = 1 },
        }),
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1417)) then
        print("FireRealm: already complete")
        return true
    end
    if not engine.player.upgraded then
        print("FireRealm: member only, skipped")
        return true
    end
    if not Wind.main() then
        print("FireRealm: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("FireRealm: " .. tostring(err))
            print("FireRealm: not complete")
            return false
        end
    end
    print("FireRealm: complete")
    return true
end

M.fire = M.main

if IS_MAIN then
    M.main()
end

return M
