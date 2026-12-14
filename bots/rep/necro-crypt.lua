--- name: Necro Crypt REP
--- keywords: necro crypt, rep, reputation, rank

-- Necro Crypt rank farm, a port of CoreFarms.NecroCryptREP: 25 old bones,
-- which is the longest single quest of the batch.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 3048, map = "castleundead", items = {
        { "Old Bone", 25, "Skeletal Viking" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Necro Crypt REP",
        faction = "Necro Crypt",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
