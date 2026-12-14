--- name: DoomWood REP
--- keywords: doomwood, rep, reputation, rank

-- DoomWood rank farm, a port of CoreFarms.DoomWoodREP: the three Shadowfall
-- war quests side by side, all carried by the same monsters.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "shadowfallwar", quests = {
        { id = 1151, items = { { "Un-Dead Tag", 15 } } },
        { id = 1152, items = { { "To Do List of Doom", 1 } } },
        { id = 1153, items = { { "Skeleton Key", 1 } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "DoomWood REP",
        faction = "DoomWood",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
