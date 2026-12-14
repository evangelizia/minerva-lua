--- name: Elemental Master REP
--- keywords: elemental master, elemental master rep, rep, reputation, rank

-- Elemental Master rank farm, a port of CoreFarms.ElementalMasterREP: the four
-- elementals of Gilead feed quest 3050 (their cores plus the mana core) and
-- quest 3298 (five of each element), both worked in the same round. Quest 3052
-- is a Dragonrune Hall map-item tour that has to be done once, and Skua's
-- member daily 3299 is left out here.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "dragonrune", quests = {
        { id = 3052, items = {},
          collect = { map = "dragonrune", items = {
              { send = 1921, item = 18873, qty = 1 },
              { send = 1922, item = 18874, qty = 1 },
              { send = 1923, item = 18875, qty = 1 },
              { send = 1924, item = 18876, qty = 1 },
          } } },
    } },
    { map = "gilead", quests = {
        { id = 3050, items = {
            { "Water Core", 1, "Water Elemental" },
            { "Fire Core", 1, "Fire Elemental" },
            { "Air Core", 1, "Wind Elemental" },
            { "Earth Core", 1, "Earth Elemental" },
            { "Mana Core", 1, "Mana Elemental" },
        } },
        { id = 3298, items = {
            { "Water Drop", 5, "Water Elemental" },
            { "Flame", 5, "Fire Elemental" },
            { "Breeze", 5, "Wind Elemental" },
            { "Stone", 5, "Earth Elemental" },
        } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Elemental Master REP",
        faction = "Elemental Master",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
