--- name: TreasureHunter REP
--- keywords: treasurehunter, treasure hunter, rep, reputation, rank

-- TreasureHunter rank farm, a port of CoreFarms.TreasureHunterREP: one rock
-- off Balboa per turn-in.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 6593, map = "stalagbite", items = {
        { "Super Specific Rock", 1, "Balboa" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "TreasureHunter REP",
        faction = "TreasureHunter",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
