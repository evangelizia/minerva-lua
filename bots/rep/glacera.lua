--- name: Glacera REP
--- keywords: glacera, rep, reputation, rank

-- Glacera rank farm, a port of CoreFarms.GlaceraREP: the four war medal
-- quests, all fed by the same monsters of the Icewind War. The Glacera story
-- has to be finished before they open.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "icewindwar", quests = {
        { id = 5597, items = { { "Frostspawn Medal", 10 } } },
        { id = 5598, items = { { "Mega Frostspawn Medal", 5 } } },
        { id = 5599, items = { { "World Ender Medal", 10 } } },
        { id = 5600, items = { { "Mega World Ender Medal", 5 } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Glacera REP",
        faction = "Glacera",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
