--- name: Ravenloss REP
--- keywords: ravenloss, rep, reputation, rank

-- Ravenloss rank farm, a port of CoreFarms.RavenlossREP: ten ChaosWeavers a
-- turn-in at Twilight Edge. Skua wants the Ravenloss saga done first.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 3445, map = "twilightedge", items = {
        { "ChaosWeaver Slain", 10, "ChaosWeaver Mage" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Ravenloss REP",
        faction = "Ravenloss",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
