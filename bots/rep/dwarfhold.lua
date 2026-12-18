--- name: Dwarfhold REP
--- keywords: dwarfhold, rep, reputation, rank

-- Dwarfhold rank farm, a port of CoreFarms.DwarfholdREP: bear skins and turtle
-- shells. Quest 319 (Seven Sisters, seven map pickups in the tavern) has to be
-- done first, and it is one-time, so it is only collected while 320 is still
-- locked.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "tavern", quests = {
        { id = 319, items = {},
          collect = { map = "tavern", items = {
              { send = 56, item = 1592, qty = 7 },
          } } },
    } },
    { map = "pines", quests = {
        { id = 320, items = { { "Bear Skin", 5, "Pine Grizzly" } } },
        { id = 321, items = { { "Red Turtle Shell", 5, "Red Shell Turtle" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Dwarfhold REP",
        faction = "Dwarfhold",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
