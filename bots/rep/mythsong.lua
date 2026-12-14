--- name: Mythsong REP
--- keywords: mythsong, rep, reputation, rank

-- Mythsong rank farm, a port of CoreFarms.MythsongREP: honey off the stingers
-- of the hive. Quest 4829 needs the Kimberly arc of the Chaos saga.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 4829, map = "beehive", items = {
        { "Honey Gathered", 10, "Stinger" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Mythsong REP",
        faction = "Mythsong",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
