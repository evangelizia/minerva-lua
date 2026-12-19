--- name: Frozen Tower
--- keywords: frozen tower, glacera, story, frozentower, syrrus, starstone, cryomancer

-- Frozen Tower, the first Glacera segment, ported from
-- GlaceraStory.FrozenTower in refs/skua-scripts: quests 3907-3937
-- (chain slot 185) in frozentower, ending at Defeat the FrostSpawn
-- Invaders. Completing it opens the Glacera Ice Token dailies
-- (3965/3966 share slot 185 at value 31), which is what the
-- Cryomancer class acquire (bots/class/cryomancer) needs from this
-- saga. Items, quantities and map nodes come from the quest
-- definitions; Divination Draft (3925) clicks two node lists whose
-- pairing is not one-to-one, so it uses Shared.collectSends the way
-- Skua clicks both map items. Skua's EquipClass swaps are not
-- ported, as in the other saga ports.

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

local QUESTS = {
    { id = 3907, steps = {
        collectStep("frozentower", {
            { send = 3022, item = "Tower Reached", qty = 1 },
        }),
    } },
    { id = 3908, steps = {
        { map = "frozentower", monster = "Polar Elemental",
            item = "Polar Ice Shattered", qty = 10 },
    } },
    { id = 3909, steps = {
        collectStep("frozentower", {
            { send = 3019, item = "Find Syrrus", qty = 1 },
        }),
    } },
    { id = 3910, steps = {
        collectStep("frozentower", {
            { send = 3004, item = "Asteroid Ore", qty = 13 },
        }),
    } },
    { id = 3911, steps = {
        { map = "frozentower", monster = "Frostwyrm",
            item = "Refugee Saved", qty = 7 },
    } },
    { id = 3912, steps = {
        { map = "frozentower", monster = "FrostDeep Dweller",
            item = "Water Starstone", qty = 1 },
    } },
    { id = 3913, steps = {
        collectStep("frozentower", {
            { send = 3005, item = "IceTen", qty = 13 },
        }),
    } },
    { id = 3914, steps = {
        { map = "frozentower", monster = "Twisted Ice",
            item = "Frozen Blood", qty = 8 },
    } },
    { id = 3915, steps = {
        collectStep("frozentower", {
            { send = 3006, item = "Fire Starstone", qty = 1 },
        }),
    } },
    { id = 3916, steps = {
        { map = "frozentower", monster = "Polar Elemental",
            item = "Polar Elemental Defeated", qty = 6 },
    } },
    { id = 3917, steps = {
        collectStep("frozentower", {
            { send = 3007, item = "Rescued Refugee", qty = 6 },
        }),
    } },
    { id = 3918, steps = {
        collectStep("frozentower", {
            { send = 3013, item = "Earth Starstone", qty = 1 },
        }),
    } },
    { id = 3919, steps = {
        collectStep("frozentower", {
            { send = 3008, item = "Dirty Ice Core", qty = 6 },
        }),
        { map = "frozentower", monster = "Polar Elemental",
            item = "Ice Sample", qty = 6 },
    } },
    { id = 3920, steps = {
        collectStep("frozentower", {
            { send = 3020, item = "Apprentice Saved", qty = 1 },
        }),
        { map = "frozentower", monster = "Polar Elemental",
            item = "Polar Elemental Guard Defeated", qty = 4 },
        { map = "frozentower", monster = "Ice Wolf",
            item = "Ice Wolf Guard Defeated", qty = 5 },
    } },
    { id = 3921, steps = {
        collectStep("frozentower", {
            { send = 3017, item = "Glacial Pearl", qty = 5 },
        }),
        { map = "frozentower", monster = "FrostDeep Dweller",
            item = "FrostDeep Venom", qty = 1 },
    } },
    { id = 3922, steps = {
        { map = "frozentower", monster = "Polar Elemental",
            item = "Energy Starstone", qty = 1 },
    } },
    { id = 3923, steps = {
        { map = "frozentower", monster = "Frostwyrm",
            item = "FrostWyrm Spine", qty = 5 },
    } },
    { id = 3924, steps = {
        collectStep("frozentower", {
            { send = 3009, item = "Chunks of Ice", qty = 6 },
        }),
    } },
    { id = 3925, steps = {
        collectSendsStep("frozentower", { 3012, 3011 }, {
            { item = "Iceweed", qty = 4 },
            { item = "Snowsage", qty = 4 },
        }),
        { map = "frozentower", monster = "Frostwyrm",
            item = "Frozen Tail", qty = 5 },
        { map = "frozentower", monster = "Arctic Eel",
            item = "Frozen Scale", qty = 5 },
    } },
    { id = 3926, steps = {
        collectStep("frozentower", {
            { send = 3021, item = "Light Starstone", qty = 1 },
        }),
    } },
    { id = 3927, steps = {
        collectStep("frozentower", {
            { send = 3014, item = "Shattered Glass", qty = 7 },
        }),
    } },
    { id = 3928, steps = {
        { map = "frozentower", monster = "Arctic Eel",
            item = "Bone Samples", qty = 6 },
    } },
    { id = 3929, steps = {
        { map = "frozentower", monster = "Polar Elemental",
            item = "BitterEdge Ice Core", qty = 6 },
    } },
    { id = 3930, steps = {
        { map = "frozentower", monster = "Twisted Ice",
            item = "Darkness Starstone", qty = 1 },
    } },
    { id = 3931, steps = {
        { map = "frozentower", monster = "Frostwyrm",
            item = "Spider Fang Amulet", qty = 1 },
    } },
    { id = 3932, steps = {
        collectStep("frozentower", {
            { send = 3016, item = "Frozen Fire", qty = 13 },
        }),
    } },
    { id = 3933, steps = {
        { map = "frozentower", monster = "Ice Wolf",
            item = "Silver for Nails", qty = 5 },
    } },
    { id = 3934, steps = {
        { map = "frozentower", monster = "Rotten Ice",
            item = "Wind Starstone", qty = 1 },
    } },
    { id = 3935, steps = {
        collectStep("frozentower", {
            { send = 3018, item = "Runestone Placed", qty = 7 },
        }),
        { map = "frozentower", monster = "Ice Wolf",
            item = "Blood of the Ice Wolf", qty = 1 },
    } },
    { id = 3936, steps = {
        { map = "frozentower", monster = "Frost Invader",
            item = "FrostSpawn Invader defeated", qty = 10 },
    } },
    { id = 3937, steps = {
        { map = "frozentower", monster = "Frost Fangbeast",
            item = "Fangbeasts defeated", qty = 15 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(3937)) then
        print("FrozenTower: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("FrozenTower: " .. tostring(err))
            print("FrozenTower: not complete")
            return false
        end
    end
    print("FrozenTower: complete")
    return true
end

M.frozenTower = M.main

if IS_MAIN then
    M.main()
end

return M
