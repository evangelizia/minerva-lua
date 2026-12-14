--- name: Arcangrove REP
--- keywords: arcangrove, rep, reputation, rank

-- Arcangrove rank farm, a port of CoreFarms.ArcangroveREP: the grove's eight
-- side quests worked together, killed wherever the grove's monsters stand.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "arcangrove", quests = {
        { id = 794, items = { { "Defeated Seed Spitter", 10 } } },
        { id = 795, items = { { "Slain Gorillaphant", 7, "Gorillaphant" } } },
        { id = 796, items = {
            { "Pretzel Root", 4 },
            { "Batch of Mustard Seeds", 3 },
        } },
        { id = 797, items = { { "Bundle of Thyme", 10 } } },
        { id = 798, items = { { "Thistle", 5 } } },
        { id = 799, items = { { "Lore-Strip Gorillaphant Steak", 8 } } },
        { id = 800, items = { { "Spool of Arcane Thread", 10 } } },
        { id = 801, items = { { "Gorillaphant Tusk", 6 } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Arcangrove REP",
        faction = "Arcangrove",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
