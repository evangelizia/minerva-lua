--- name: Brethwren REP
--- keywords: brethwren, birds with harms, rep, reputation, rank

-- Brethwren rank farm, a port of CoreFarms.BrethwrenREP: quest 8989 asks for
-- ten Turkonians a turn-in at Birds With Harms. That map only exists during
-- Harvest Day, and quest 8989 needs the Birds With Harms storyline finished,
-- which Skua runs from its own BrethwrenREP script. Off-season the hunt simply
-- reports that the room cannot be joined.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 8989, map = "birdswithharms", items = {
        { "Turkonians Beaten", 10, "Turkonian" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Brethwren REP",
        faction = "Brethwren",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
