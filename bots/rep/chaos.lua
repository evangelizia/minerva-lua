--- name: Chaos REP
--- keywords: chaos, rep, reputation, rank

-- Chaos rank farm, a port of CoreFarms.ChaosREP: one quest (3594, Embrace
-- Your Chaos) for the whole run, worked on whatever stands in Mount Doomskull.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 3594, map = "mountdoomskull",
        items = { { "Chaos Power Increased", 6 } } },
}

function M.main(rank)
    return Rep.farm({
        name = "Chaos REP",
        faction = "Chaos",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
