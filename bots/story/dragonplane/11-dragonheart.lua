--- name: DragonHeart
--- keywords: story, etherstorm wastes, dragonheart, dragon heart, ward the heart, purify the plane, dracolich disconnection, avatar of desolich, desolich

-- DragonHeart, ported from EtherStormWastes.DragonHeart in
-- refs/skua-scripts: quests 3523-3535 (chain slot 160, values
-- 23-35) in dragonheart, severing the four elemental links
-- and facing the Avatar of Desolich. Items, quantities and
-- map nodes come from the quest definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Dragonhame = require("bots.story.dragonplane.10-dragonhame")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 3523, steps = {
        collectStep("dragonheart", {
            { send = 2660, item = "Ward Placed", qty = 5 },
        }),
    } },
    { id = 3524, steps = {
        { map = "dragonheart", monster = "Infected Dragonling",
            item = "Infected Dragon Slain", qty = 6 },
    } },
    { id = 3525, steps = {
        collectStep("dragonheart", {
            { send = 2661, item = "Node Purified", qty = 1 },
        }),
    } },
    { id = 3526, steps = {
        { map = "dragonheart", monster = "Zombie Dragon",
            item = "Zombie Subdued", qty = 10 },
    } },
    { id = 3527, steps = {
        collectStep("dragonheart", {
            { send = 2662, item = "Water Purified", qty = 1 },
        }),
        { map = "dragonheart", monster = "Proto-Water Dracolich",
            item = "Water Link Weakened", qty = 5 },
    } },
    { id = 3528, steps = {
        collectStep("dragonheart", {
            { send = 2663, item = "Clean Water", qty = 7 },
        }),
    } },
    { id = 3529, steps = {
        collectStep("dragonheart", {
            { send = 2664, item = "Fire Purified", qty = 1 },
        }),
        { map = "dragonheart", monster = "Proto-Fire Dracolich",
            item = "Fire Link Weakened", qty = 6 },
    } },
    { id = 3530, steps = {
        collectStep("dragonheart", {
            { send = 2665, item = "Pure Fire", qty = 7 },
        }),
    } },
    { id = 3531, steps = {
        collectStep("dragonheart", {
            { send = 2666, item = "Earth Purified", qty = 1 },
        }),
        { map = "dragonheart", monster = "Proto-Earth Dracolich",
            item = "Earth Link Weakened", qty = 7 },
    } },
    { id = 3532, steps = {
        collectStep("dragonheart", {
            { send = 2667, item = "Stones", qty = 7 },
        }),
    } },
    { id = 3533, steps = {
        collectStep("dragonheart", {
            { send = 2668, item = "Air Purified", qty = 1 },
        }),
        { map = "dragonheart", monster = "Proto-Air Dracolich",
            item = "Air Link Weakened", qty = 8 },
    } },
    { id = 3534, steps = {
        { map = "dragonheart", monster = "Deluge Dracolich",
            item = "Water Link Severed", qty = 1 },
        { map = "dragonheart", monster = "Inferno Dracolich",
            item = "Fire Link Severed", qty = 1 },
        { map = "dragonheart", monster = "Granite Dracolich",
            item = "Earth Link Severed", qty = 1 },
        { map = "dragonheart", monster = "Tempest Dracolich",
            item = "Air Link Severed", qty = 1 },
    } },
    { id = 3535, steps = {
        { map = "dragonheart", monster = "Avatar of Desolich",
            item = "Avatar Slain", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(3535)) then
        print("DragonHeart: already complete")
        return true
    end
    if not Dragonhame.main() then
        print("DragonHeart: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("DragonHeart: " .. tostring(err))
            print("DragonHeart: not complete")
            return false
        end
    end
    print("DragonHeart: complete")
    return true
end

M.dragonHeart = M.main

if IS_MAIN then
    M.main()
end

return M
