--- name: Druid Grove REP
--- keywords: druid grove, rep, reputation, rank

-- Druid Grove rank farm, a port of CoreFarms.DruidGroveREP: geodes off the
-- crystal rocks of Bloodtusk.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 3049, map = "bloodtusk", items = {
        { "Geode", 25, "Crystal-Rock" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Druid Grove REP",
        faction = "Druid Grove",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
