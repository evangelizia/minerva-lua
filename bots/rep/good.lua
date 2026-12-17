--- name: Good REP
--- keywords: good, rep, reputation, rank, alignment

-- Good rank farm, a port of CoreFarms.GoodREP. Skua's script runs the
-- PoisonForest storyline first for the better quest 1952; that story is not
-- ported, so this uses the fallback pair: slimes at Swordhaven Bridge to
-- rank 4, then tomb raiding at Castle Undead (members: Grumble in the sewer,
-- no rank needed). Quest 372 cannot be accepted below rank 4, so it carries
-- minRank and the slimes run first.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 369, map = "swordhavenbridge",
        items = { { "Slime in a Jar", 6, "Slime" } } },
    { quest = 372, map = "castleundead", minRank = 4,
        items = { { "Chaorrupted Skull", 5 } } },
    { quest = 371, map = "sewer", member = true,
        items = { { "Grumble's Fang", 1, "Grumble" } } },
}

function M.main(rank)
    return Rep.farm({
        name = "Good REP",
        faction = "Good",
        rank = rank,
        alignment = 1,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
