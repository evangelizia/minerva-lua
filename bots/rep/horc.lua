--- name: Horc REP
--- keywords: horc, rep, reputation, rank

-- Horc rank farm, a port of CoreFarms.HorcREP: three corrupted pieces off the
-- three chaotic beasts of Bloodtusk War.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 1265, map = "bloodtuskwar", items = {
        { "Chaorrupted Eye", 3, "Chaotic Lemurphant" },
        { "Chaorrupted Tentacle", 5, "Chaotic Horcboar" },
        { "Chaorrupted Tusk", 5, "Chaotic Chinchilizard" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Horc REP",
        faction = "Horc",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
