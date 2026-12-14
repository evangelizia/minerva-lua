--- name: Carcossa Court REP
--- keywords: carcossa court, rep, reputation, rank

-- Carcossa Court rank farm, a port of CoreFarms.CarcossaCourtRep: the three
-- temple quests, of which only the ones the story has opened are taken.
-- Skua registers them in unlocked groups; a quest that refuses here is simply
-- left out.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "templeofdoom", quests = {
        { id = 10810, items = { { "Withered Light", 9 } } },
        { id = 10811, items = { { "Blank Space", 3 } } },
        { id = 10812, items = { { "Leech Innards", 50 } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Carcossa Court REP",
        faction = "Carcossa Court",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
