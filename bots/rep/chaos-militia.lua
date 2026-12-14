--- name: Chaos Militia REP
--- keywords: chaos militia, rep, reputation, rank

-- Chaos Militia rank farm, a port of CoreFarms.ChaosMilitiaREP: one tabard
-- quest worked through the Citadel's inquisitors.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 5775, map = "citadel", items = {
        { "Inquisitor's Tabard", 10, "Inquisitor Guard" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Chaos Militia REP",
        faction = "Chaos Militia",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
