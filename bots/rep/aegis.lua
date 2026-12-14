--- name: Aegis REP
--- keywords: aegis, rep, reputation, rank

-- Aegis rank farm, a port of CoreFarms.AegisREP: three duel quests run
-- together off the two duellists of Skytower.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "skytower", quests = {
        { id = 4900, items = {
            { "Assassins Handed To Them", 6, "Seraphic Assassin" },
            { "Warrior Butt Beaten", 6, "Virtuous Warrior" },
        } },
        { id = 4910, items = { { "Warriors Dueled", 10, "Virtuous Warrior" } } },
        { id = 4914, items = { { "Seraphic Assassin Dueled", 10, "Seraphic Assassin" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Aegis REP",
        faction = "Aegis",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
