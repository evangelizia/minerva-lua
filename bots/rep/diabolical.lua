--- name: Diabolical REP
--- keywords: diabolical, rep, reputation, rank

-- Diabolical rank farm, a port of CoreFarms.DiabolicalREP: the third task
-- off the Tiger Leeches of Mudluk, with the two unlocking tasks hunted first
-- when the account has not done them. They are one-time quests, so their
-- refusal after the first pass is expected.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "mudluk", quests = {
        { id = 7875, items = { { "Everlasting Scale", 1, nil, "timevoid" } } },
        { id = 7876, items = { { "Chaotic Arachnid's Flesh", 1, nil, "twilightedge" } } },
        { id = 7877, items = { { "Swamped Leech Tooth", 1, "Tiger Leech" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Diabolical REP",
        faction = "Diabolical",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
