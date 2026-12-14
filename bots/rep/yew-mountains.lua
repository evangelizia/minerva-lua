--- name: Yew Mountains REP
--- keywords: yew mountains, yewmountains, rep, reputation, rank

-- Yew Mountains rank farm, a port of CoreFarms.YewMountainsREP: the Thelima
-- City quests for free accounts, Gemrald's shard for members. Skua also runs
-- the daily training quest 10342 while it is up, which this leaves to the
-- daily bots.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "thelimacity", quests = {
        { id = 10341, items = { { "Drow Tested", 9 } } },
        { id = 10346, items = { { "Snowbeard's Bag of Gold", 1 } } },
    } },
    { map = "dwarfhold", member = true, quests = {
        { id = 10345, items = { { "Gemrald Shard", 1, "Gemrald" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Yew Mountains REP",
        faction = "Yew Mountains",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
