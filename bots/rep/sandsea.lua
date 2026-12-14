--- name: Sandsea REP
--- keywords: sandsea, rep, reputation, rank

-- Sandsea rank farm, a port of CoreFarms.SandseaREP: five quests off the
-- camels and cactus creepers of the Sandsea.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "sandsea", quests = {
        { id = 916, items = { { "Bupers Camel Document", 10, "Bupers Camel" } } },
        { id = 917, items = {
            { "Camel Skull", 2, "Bupers Camel" },
            { "Cactus Creeper Head", 8, "Cactus Creeper" },
        } },
        { id = 919, items = { { "Barrel of Desert Water", 10, "Bupers Camel" } } },
        { id = 921, items = {
            { "Oasis Jewelry Piece", 4, "Bupers Camel" },
            { "Sandsea Cotton", 8, "Cactus Creeper" },
        } },
        { id = 922, items = { { "Flexible Camel Spit", 7, "Bupers Camel" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Sandsea REP",
        faction = "Sandsea",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
