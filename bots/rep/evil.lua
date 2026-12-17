--- name: Evil REP
--- keywords: evil, rep, reputation, rank, alignment

-- Evil rank farm, a port of CoreFarms.EvilREP: slimes at Swordhaven Bridge to
-- rank 4, then bone collecting at Castle Undead (members: the furniture hunt
-- in Sleuthhound, which Skua prefers, no rank needed). Quest 367 cannot be
-- accepted below rank 4, so it carries minRank and the slimes run first.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 364, map = "swordhavenbridge",
        items = { { "Youthanize", 1, "Slime" } } },
    { quest = 367, map = "castleundead", minRank = 4,
        items = { { "Replacement Tibia", 6 }, { "Phalanges", 3 } } },
    { quest = 366, map = "sleuthhound", member = true,
        items = {
            { "Chair", 4, "Chair" },
            { "Table", 2, "Table" },
            { "Bookcase", 1, "Bookcase" },
        } },
}

function M.main(rank)
    return Rep.farm({
        name = "Evil REP",
        faction = "Evil",
        rank = rank,
        alignment = 2,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
