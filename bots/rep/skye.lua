--- name: Skye REP
--- keywords: skye, rep, reputation, rank

-- Skye rank farm, a port of CoreFarms.SkyeREP: four quests off whatever
-- stands at the bottom of Balemorale's tenth room. Quest 9125 of the Sea
-- Voice story has to be done first.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "balemorale", quests = {
        { id = 9709, items = { { "Paladin's Pledge", 10 } } },
        { id = 9710, items = { { "Skye Knot", 10 } } },
        { id = 9711, items = { { "Noble Crest", 10 } } },
        { id = 9717, items = {
            { "Knight Scolded", 1 },
            { "Paladin Scolded", 1 },
        } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Skye REP",
        faction = "Skye",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
