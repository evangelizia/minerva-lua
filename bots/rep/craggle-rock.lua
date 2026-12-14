--- name: CraggleRock REP
--- keywords: cragglerock, rep, reputation, rank

-- CraggleRock rank farm, a port of CoreFarms.CraggleRockREP: the star of the
-- sandsea off one wandering monster, hunted here by the drop table rather
-- than by the map id Skua pins.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 7277, map = "wanders", items = {
        { "Star of the Sandsea", 1 },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "CraggleRock REP",
        faction = "CraggleRock",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
