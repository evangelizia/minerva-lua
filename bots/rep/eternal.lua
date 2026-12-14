--- name: Eternal REP
--- keywords: eternal, rep, reputation, rank

-- Eternal rank farm, a port of CoreFarms.EternalREP: the black and white gems
-- of the pyramid. Skua kills its two monsters by map id; here the gems are
-- hunted by the drop table instead.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 5198, map = "fourdpyramid", items = {
        { "White Gem", 2 },
        { "Black Gem", 2 },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Eternal REP",
        faction = "Eternal",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
