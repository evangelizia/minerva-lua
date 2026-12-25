--- name: FireStorm
--- keywords: story, etherstorm wastes, firestorm, fire storm, something smells rotten, play with fire, set me on fire, walk through fire, everything's on fire, baby's on fire, ssikari

-- FireStorm, ported from EtherStormWastes.FireStorm in
-- refs/skua-scripts: quests 1532-1547 (chain slot 61, values
-- 1-7) in firestorm, the first Etherstorm Wastes section.
-- Items, quantities and map nodes come from the quest
-- definitions; Sulfuric Core is 10 by the definition, where
-- Skua hunts 8.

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
    { id = 1532, steps = {
        { map = "firestorm", monster = "Sulfur Imp",
            item = "Sulfuric Core", qty = 10 },
        { map = "firestorm", monster = "Sulfur Imp",
            item = "Enchanted Lava Bucket", qty = 1 },
    } },
    { id = 1533, steps = {
        { map = "firestorm", monster = "Living Fire",
            item = "Essence of Flame", qty = 15 },
    } },
    { id = 1542, steps = {
        collectStep("firestorm", {
            { send = 784, item = "Bucketful of Lava", qty = 13 },
        }),
    } },
    { id = 1543, steps = {
        collectStep("firestorm", {
            { send = 785, item = "Altar Reached", qty = 1 },
        }),
    } },
    { id = 1545, steps = {
        collectStep("firestorm", {
            { send = 786, item = "Sacred Flame Seed", qty = 20 },
        }),
    } },
    { id = 1546, steps = {
        { map = "firestorm", monster = "FireStorm Hatchling",
            item = "Baby Dragon Wrangled", qty = 20 },
    } },
    { id = 1547, steps = {
        { map = "firestorm", monster = "Ssikari",
            item = "Ssikari Defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1547)) then
        print("FireStorm: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("FireStorm: " .. tostring(err))
            print("FireStorm: not complete")
            return false
        end
    end
    print("FireStorm: complete")
    return true
end

M.fireStorm = M.main

if IS_MAIN then
    M.main()
end

return M
