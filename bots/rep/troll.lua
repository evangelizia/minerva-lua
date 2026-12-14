--- name: Troll REP
--- keywords: troll, rep, reputation, rank

-- Troll rank farm, a port of CoreFarms.TrollREP: the same three corrupted
-- pieces of Bloodtusk War, for the other side of the war.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 1263, map = "bloodtuskwar", items = {
        { "Chaorrupted Eye", 3, "Chaotic Lemurphant" },
        { "Chaorrupted Tentacle", 5, "Chaotic Horcboar" },
        { "Chaorrupted Tusk", 5, "Chaotic Chinchilizard" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Troll REP",
        faction = "Troll",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
