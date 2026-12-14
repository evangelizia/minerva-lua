--- name: Pet Tamer REP
--- keywords: pet tamer, rep, reputation, rank

-- Pet Tamer rank farm, a port of CoreFarms.PetTamerREP: one Mogzard capture
-- per turn-in, down in Greenguard West.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 5261, map = "greenguardwest", items = {
        { "Mogzard Captured", 1, "Mogzard" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Pet Tamer REP",
        faction = "Pet Tamer",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
