--- name: Etherstorm REP
--- keywords: etherstorm, rep, reputation, rank

-- Etherstorm rank farm, a port of CoreFarms.EtherStormREP: hats for quest 3494.
-- Skua saves state in etherwardes but does the killing in waterstorm.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 3494, map = "waterstorm", items = {
        { "Marsh Leather", 8 },
        { "Silvery Fins", 4 },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Etherstorm REP",
        faction = "Etherstorm",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
