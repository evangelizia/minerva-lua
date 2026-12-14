--- name: Infernal Army REP
--- keywords: infernal army, rep, reputation, rank

-- Infernal Army rank farm, a port of CoreFarms.InfernalArmyREP: one living
-- brimstone a turn-in.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 5707, map = "dreadfire", items = {
        { "Living Brimstone Defeated", 1, "Living Brimstone" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Infernal Army REP",
        faction = "Infernal Army",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
