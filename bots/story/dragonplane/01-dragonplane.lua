--- name: DragonPlane
--- keywords: story, dragonplane, dragon plane, explore the dragonplane, lots of fiber, carrying the torches, breaking chains, soil sprites, cripple the earth prime, ward of the stone, moganth, x'dir

-- DragonPlane and the Earth Realm, ported from
-- EtherStormWastes.DragonPlane in refs/skua-scripts: quests
-- 1384-1395 (chain slot 56, values 1-12), ending at Meet me in
-- the Water Realm. The free part (1384-1393) explores the
-- DragonPlane, attunes to Earth and defeats Moganth; the member
-- tail (1394-1395) attunes to Water and opens the Water Realm.
-- Items, quantities and map nodes come from the quest
-- definitions. Explore The DragonPlane (1384) clicks five
-- different realm nodes, so it sends the whole node list until
-- every found item lands, the way Skua's MapItemQuest does.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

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

local FREE_QUESTS = {
    { id = 1384, steps = {
        collectSendsStep("dragonplane", { 682, 683, 684, 685, 686 }, {
            { item = "Earth Realm Found", qty = 1 },
            { item = "Water Realm Found", qty = 1 },
            { item = "Air Realm Found", qty = 1 },
            { item = "Fire Realm Found", qty = 1 },
            { item = "DragonGate Found", qty = 1 },
        }),
    } },
    { id = 1385, steps = {
        { map = "dragonplane", monster = "Fire Elemental",
            item = "Fire Fiber", qty = 3 },
        { map = "dragonplane", monster = "Earth Elemental",
            item = "Earth Fiber", qty = 3 },
        { map = "dragonplane", monster = "Water Elemental",
            item = "Water Fiber", qty = 3 },
        { map = "dragonplane", monster = "Wind Elemental",
            item = "Air Fiber", qty = 3 },
    } },
    { id = 1386, steps = {
        collectStep("dragonplane", {
            { send = 687, item = "Attuning Torch Placed", qty = 6 },
        }),
    } },
    { id = 1387, steps = {
        collectStep("dragonplane", {
            { send = 688, item = "X'Dir Found", qty = 1 },
        }),
    } },
    { id = 1388, steps = {
        { map = "dragonplane", monster = "Earth Elemental",
            item = "Earth Elemental Destroyed", qty = 5 },
        { map = "dragonplane", monster = "Living Earth",
            item = "Living Earth Destroyed", qty = 5 },
    } },
    { id = 1389, steps = {
        collectStep("dragonplane", {
            { send = 689, item = "Soil Sprite Captured", qty = 5 },
        }),
    } },
    { id = 1390, steps = {
        { map = "dragonplane", monster = "Living Earth",
            item = "Stone Sigil", qty = 10 },
    } },
    { id = 1391, steps = {
        collectStep("dragonplane", {
            { send = 696, item = "Stone Ward Placed", qty = 5 },
        }),
    } },
    { id = 1392, steps = {
        { map = "dragonplane", monster = "Moganth",
            item = "Dracoscintilla Terra", qty = 1 },
    } },
    { id = 1393, steps = {
        collectStep("dragonplane", {
            { send = 688, item = "X'Dir Found", qty = 1 },
        }),
    } },
}

local MEMBER_QUESTS = {
    { id = 1394, steps = {
        collectStep("dragonplane", {
            { send = 687, item = "Attuning Torch Placed", qty = 6 },
        }),
    } },
    { id = 1395, steps = {
        collectStep("water", {
            { send = 688, item = "X'Dir Found", qty = 1 },
        }),
    } },
}

local function runQuests(quests)
    for _, entry in ipairs(quests) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then return false, err end
    end
    return true
end

function M.main()
    if Shared.chainCompleted(bot.quest(1395)) then
        print("DragonPlane: already complete")
        return true
    end
    local ok, err = runQuests(FREE_QUESTS)
    if not ok then
        print("DragonPlane: " .. tostring(err))
        print("DragonPlane: not complete")
        return false
    end
    if not engine.player.upgraded then
        print("DragonPlane: member quests 1394-1395 skipped")
        print("DragonPlane: complete")
        return true
    end
    ok, err = runQuests(MEMBER_QUESTS)
    if not ok then
        print("DragonPlane: " .. tostring(err))
        print("DragonPlane: not complete")
        return false
    end
    print("DragonPlane: complete")
    return true
end

M.dragonPlane = M.main

if IS_MAIN then
    M.main()
end

return M
