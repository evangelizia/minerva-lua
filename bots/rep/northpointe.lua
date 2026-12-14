--- name: Northpointe REP
--- keywords: northpointe, rep, reputation, rank

-- Northpointe rank farm, a port of CoreFarms.NorthpointeREP: sage off the
-- grim stalkers.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 4027, map = "northpointe", items = {
        { "Bunch of Sage", 10, "Grim Stalker" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Northpointe REP",
        faction = "Northpointe",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
