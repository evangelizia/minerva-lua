--- name: Monster Hunter REP
--- keywords: monster hunter, rep, reputation, rank

-- Monster Hunter rank farm, a port of CoreFarms.MonsterHunterREP: the two
-- capture quests and the parasite one, all on the pilgrimage road.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "pilgrimage", quests = {
        { id = 5849, items = {
            { "Spiderwing Captured", 4, "SpiderWing" },
            { "Urstrix Captured", 4, "Urstrix" },
        } },
        { id = 5850, items = { { "Ravenous Parasites Slain", 7, "Ravenous Parasite" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Monster Hunter REP",
        faction = "Monster Hunter",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
