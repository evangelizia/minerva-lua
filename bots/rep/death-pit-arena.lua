--- name: Death Pit Arena REP
--- keywords: death pit arena, rep, reputation, rank

-- Death Pit Arena rank farm, a port of CoreFarms.DeathPitArenaREP: General
-- Hun'Gar, once per turn-in. Skua checks quest 5154 (Pax) is available before
-- it starts, which only says the saga is done.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 5153, map = "deathpit", items = {
        { "General Hun'Gar Defeated", 1, "General Hun'Gar" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Death Pit Arena REP",
        faction = "Death Pit Arena",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
