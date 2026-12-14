--- name: Somnia REP
--- keywords: somnia, rep, reputation, rank

-- Somnia rank farm, a port of CoreFarms.SomniaREP: truffles, ore and silk
-- from the three dream creatures of Somnia.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "somnia", quests = {
        { id = 7665, items = { { "Dream Truffle", 8, "Nightspore" } } },
        { id = 7666, items = { { "Orphium Ore", 8, "Orpheum Elemental" } } },
        { id = 7669, items = { { "Dreamsilk", 5, "Dream Larva" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Somnia REP",
        faction = "Somnia",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
