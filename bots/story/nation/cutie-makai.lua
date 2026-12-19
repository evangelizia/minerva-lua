--- name: Cutie Makai
--- keywords: cutie makai, cutiemakai, story, citadel ruins, nation, drearia, pink

-- Cutie Makai, ported from CitadelRuins.CutieMakaisQuest in
-- refs/skua-scripts: quests 4312-4325 (chain slot 194, values
-- 1-14) across drearia, swordhavenpink, sewerpink, pinewoodpink
-- and citadel, ending at Fuzzy Run Minigame (4325). Items,
-- quantities and map nodes come from the quest definitions.
-- No EquipClass swaps in Skua here to skip.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 4312, steps = {
        collectStep("drearia", {
            { send = 3485, item = "Drearia Explored", qty = 1 },
        }),
        { map = "drearia", monster = "Dark Makai",
            item = "Dark Makai Notes", qty = 1 },
        { map = "drearia", monster = "Evil Elemental",
            item = "Evil Elemental Notes", qty = 1 },
        { map = "drearia", monster = "Green Rat",
            item = "Green Rat Notes", qty = 1 },
    } },
    { id = 4313, steps = {
        { map = "drearia", monster = "Dark Makai",
            item = "Cluster of Seeds", qty = 5 },
    } },
    { id = 4314, steps = {
        collectStep("drearia", {
            { send = 3466, item = "Front Door Unlocked", qty = 1 },
        }),
        { map = "drearia", monster = "Green Rat",
            item = "Front Door Key", qty = 1 },
    } },
    { id = 4315, steps = {
        collectStep("drearia", {
            { send = 3467, item = "House Explored", qty = 1 },
        }),
        { map = "drearia", monster = "Green Rat",
            item = "Defeated Varmint", qty = 3 },
    } },
    { id = 4316, steps = {
        collectStep("drearia", {
            { send = 3468, item = "Bookcase Clicked", qty = 1 },
        }),
    } },
    { id = 4317, steps = {
        collectStep("swordhavenpink", {
            { send = 3469, item = "Artix Found", qty = 1 },
        }),
    } },
    { id = 4318, steps = {
        collectStep("swordhavenpink", {
            { send = 3486, item = "Pink Bow Collected", qty = 5 },
        }),
        { map = "swordhavenpink", monster = "Pink Slime",
            item = "Squished Pink Slime", qty = 8 },
    } },
    { id = 4319, steps = {
        { map = "sewerpink", monster = "Pink Rat",
            item = "Pink Rat Defeated", qty = 5 },
    } },
    { id = 4320, steps = {
        { map = "sewerpink", monster = "Cutie Grumbley",
            item = "Pink Teddy Bear", qty = 1 },
    } },
    { id = 4321, steps = {
        collectStep("pinewoodpink", {
            { send = 3470, item = "Pinewood Patrolled", qty = 1 },
        }),
        { map = "pinewoodpink", monster = "Pink Grizzly",
            item = "Pink Teddy Bear", qty = 5 },
    } },
    { id = 4322, steps = {
        collectStep("pinewoodpink", {
            { send = 3471, item = "Bushes Unpinked", qty = 5 },
        }),
        { map = "pinewoodpink", monster = "Pink Shell Turtle",
            item = "Bows", qty = 5 },
    } },
    { id = 4323, steps = {
        { map = "pinewoodpink", monster = "Sparkletooth",
            item = "Citadorable Plans", qty = 1 },
    } },
    { id = 4324, steps = {
        collectStep("citadel", {
            { send = 3472, item = "Cute Makai Found", qty = 1 },
        }),
    } },
    { id = 4325, steps = {
        { map = "pinewoodpink", monster = "Pink Grizzly",
            item = "Chaos Fuzzies", qty = 30 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(4325)) then
        print("CutieMakai: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("CutieMakai: " .. tostring(err))
            print("CutieMakai: not complete")
            return false
        end
    end
    print("CutieMakai: complete")
    return true
end

M.cutieMakai = M.main

if IS_MAIN then
    M.main()
end

return M
