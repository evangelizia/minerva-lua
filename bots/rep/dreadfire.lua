--- name: Dreadfire REP
--- keywords: dreadfire, rep, reputation, rank

-- Dreadfire rank farm, a port of CoreFarms.DreadfireREP: crystal orbs off the
-- arcane crystals of Dreadfire.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 5697, map = "dreadfire", items = {
        { "Perfect Crystal Orb", 1, "Arcane Crystal" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Dreadfire REP",
        faction = "Dreadfire",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
