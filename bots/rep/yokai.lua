--- name: Yokai REP
--- keywords: yokai, rep, reputation, rank

-- Yokai rank farm, a port of CoreFarms.YokaiREP: three pieces of pockey off
-- the Pockey Chews of Dragonkoiz.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 383, map = "dragonkoiz", items = {
        { "Piece of Pockey", 3, "Pockey Chew" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Yokai REP",
        faction = "Yokai",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
