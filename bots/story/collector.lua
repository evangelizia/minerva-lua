--- name: Collector Story
--- keywords: collector, terrarium, summer 2015, story, dustbunny, catapult

-- The Collector storyline, ported from CoreSummer.Collector in
-- Story/Summer2015AdventureMap/CoreSummer.cs: the slot 54 chain
-- (1293-1348) through the Terrarium, Pre-Historic and Future maps,
-- ending at the Collector boss. Can you find them? (1298) and You've
-- Been Looking Everywhere! (1299) click whole node lists, so they use
-- Shared.collectSends. Items and quantities come from the quest
-- definitions (the wiki's Collector pages do not document this old
-- Summer 2015 chain; its location and monster pages do confirm the
-- map order and the Collector Vanquished drop).

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function collectSendsStep(map, sends, items)
    return { run = function()
        return Shared.collectSends(map, sends, items, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 1293, steps = {
        { map = "terrarium", collect = {
            { send = 586, item = "Fishbowl Explored!", qty = 1 },
        } },
    } },
    { id = 1294, steps = {
        { map = "terrarium", monster = "Dustbunny of Doom",
            item = "Dust Bunny Defluffed", qty = 8 },
    } },
    { id = 1295, steps = {
        { map = "terrarium", collect = {
            { send = 587, item = "Airhole Found!", qty = 10 },
        } },
    } },
    { id = 1296, steps = {
        { map = "terrarium", collect = {
            { send = 588, item = "Food Pellet Found!", qty = 12 },
        } },
    } },
    { id = 1297, steps = {
        { map = "terrarium", monster = "Death on Wings",
            item = "Protein Acquired", qty = 20 },
    } },
    { id = 1298, steps = {
        collectSendsStep("terrarium", { 589, 590, 591, 592, 593 }, {
            { item = "Pin 1", qty = 1 },
            { item = "Pin 2", qty = 1 },
            { item = "Hero Trapper", qty = 1 },
            { item = "Board", qty = 1 },
            { item = "Spring", qty = 1 },
        }),
    } },
    { id = 1299, steps = {
        collectSendsStep("terrarium", { 593, 594, 595, 596, 604 }, {
            { item = "Popsicle Stick", qty = 1 },
            { item = "Rubber band", qty = 1 },
            { item = "Bottle Cap", qty = 1 },
        }),
    } },
    { id = 1300, steps = {
        { map = "terrarium", monster = "Death on Wings",
            item = "Bug Guts' slime", qty = 12 },
    } },
    { id = 1308, steps = {
        { map = "terrarium", monster = "Doppleganger Of Fred",
            item = "Doppelganger Demolished!", qty = 1 },
        { map = "terrarium", monster = "Doppleganger of Will",
            item = "Doppelganger Destroyed!", qty = 1 },
    } },
    { id = 1309, steps = {
        { map = "terrarium", collect = {
            { send = 604, item = "Catapault Climbed!", qty = 1 },
        } },
    } },
    { id = 1339, steps = {
        { map = "prehistoric", monster = "Gigantosaurus",
            item = "Sharp Armor Segement", qty = 10 },
    } },
    { id = 1340, steps = {
        { map = "prehistoric", collect = {
            { send = 630, item = "Tree Felled", qty = 11 },
        } },
    } },
    { id = 1341, steps = {
        { map = "prehistoric", monster = "Gigantosaurus",
            item = "Sticky Dino Spit", qty = 8 },
    } },
    { id = 1342, steps = {
        { map = "prehistoric", collect = {
            { send = 631, item = "Ptero-trap Placed", qty = 4 },
        } },
    } },
    { id = 1343, steps = {
        { map = "prehistoric", monster = "Mother TerrorDOOMKill",
            item = "TerrorDOOMkill Slain", qty = 1 },
    } },
    { id = 1344, steps = {
        { map = "future", monster = "Alien Dino", item = "Scythe Shooter", qty = 1 },
    } },
    { id = 1345, steps = {
        { map = "future", collect = {
            { send = 632, item = "Surveillance Disabled", qty = 2 },
        } },
    } },
    { id = 1346, steps = {
        { map = "future", collect = {
            { send = 633, item = "Large Shard Found", qty = 7 },
        } },
    } },
    { id = 1347, steps = {
        { map = "future", monster = "Red-Eyed Alien",
            item = "Small Fragment Acquired", qty = 5 },
        { map = "future", monster = "Red-Eyed Alien",
            item = "Medium Piece Acquired", qty = 5 },
    } },
    { id = 1348, steps = {
        { map = "future", monster = "The Collector",
            item = "Collector Vanquished", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1348)) then
        print("Collector: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps)
        if not ok then
            print("Collector: " .. tostring(err))
            print("Collector: not complete")
            return false
        end
    end
    print("Collector: complete")
    return true
end

M.collector = M.main

if IS_MAIN then
    M.main()
end

return M
