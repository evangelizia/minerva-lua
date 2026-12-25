--- name: EarthStorm
--- keywords: story, etherstorm wastes, earthstorm, earth storm, chrysalis of flames, glittering secrets, aria, crystal skulls, arradia, shard spinner

-- EarthStorm, ported from EtherStormWastes.EarthStorm in
-- refs/skua-scripts: quests 1633-1639 (chain slot 61, values
-- 22-28) in earthstorm, the last of the four storm maps.
-- Items, quantities and map nodes come from the quest
-- definitions; Shattered Heat and the two decoder drops are
-- 10 and 8 by the definitions, where Skua hunts 5 and 6.
-- Crystal Skull is a permanent item, so copies already held
-- count toward 1638.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local WaterStorm = require("bots.story.dragonplane.08-waterstorm")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 1633, steps = {
        { map = "earthstorm", monster = "Wind Elemental",
            item = "Still Wind", qty = 5 },
        { map = "earthstorm", monster = "Water Elemental",
            item = "Toxic Water", qty = 5 },
        { map = "earthstorm", monster = "Earth Elemental",
            item = "Shaken Stones", qty = 5 },
        { map = "earthstorm", monster = "Fire Elemental",
            item = "Snuffed Flame", qty = 5 },
    } },
    { id = 1634, steps = {
        collectStep("earthstorm", {
            { send = 860, item = "Glowing Coal", qty = 3 },
        }),
        { map = "earthstorm", monster = "Crystallized Living Fire",
            item = "Shattered Heat", qty = 10 },
        { map = "earthstorm", monster = "Sapphire Golem",
            item = "Aqua Libertas", qty = 5 },
    } },
    { id = 1635, steps = {
        collectStep("earthstorm", {
            { send = 862, item = "Water Secrets Unlocked", qty = 8 },
        }),
        { map = "earthstorm", monster = "Crystalized Jellyfish",
            item = "Water Shell Matrix Decoder", qty = 8 },
        { map = "earthstorm", monster = "Diamond Golem",
            item = "Diamond CrystalCutter", qty = 8 },
    } },
    { id = 1636, steps = {
        collectStep("earthstorm", {
            { send = 861, item = "Crystal Striker", qty = 8 },
            { send = 863, item = "Tone Sounded", qty = 1 },
        }),
        { map = "earthstorm", monster = "Shard Spinner",
            item = "G Tone", qty = 2 },
        { map = "earthstorm", monster = "Shard Spinner",
            item = "B Tone", qty = 2 },
        { map = "earthstorm", monster = "Shard Spinner",
            item = "D Tone", qty = 2 },
        { map = "earthstorm", monster = "Shard Spinner",
            item = "E Tone", qty = 2 },
        { map = "earthstorm", monster = "Emerald Golem",
            item = "Greenglass Bells", qty = 8 },
    } },
    { id = 1637, steps = {
        { map = "earthstorm", monster = "Ruby Golem",
            item = "Crystalline Heat", qty = 12 },
    } },
    { id = 1638, steps = {
        { map = "earthstorm", monster = "Amethite",
            item = "Crystal Skull", qty = 4 },
    } },
    { id = 1639, steps = {
        { map = "earthstorm", monster = "Arradia",
            item = "Proto-Earth Prime Dragon Subdued", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1639)) then
        print("EarthStorm: already complete")
        return true
    end
    if not WaterStorm.main() then
        print("EarthStorm: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("EarthStorm: " .. tostring(err))
            print("EarthStorm: not complete")
            return false
        end
    end
    print("EarthStorm: complete")
    return true
end

M.earthStorm = M.main

if IS_MAIN then
    M.main()
end

return M
