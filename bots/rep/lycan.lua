--- name: Lycan REP
--- keywords: lycan, rep, reputation, rank

-- Lycan rank farm, a port of CoreFarms.LycanREP: Sanguine masks. Quest 537
-- has to be finished first, which Skua reads as a completed quest.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 537, map = "lycan", items = {
        { "Sanguine Mask", 1, "Sanguine" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Lycan REP",
        faction = "Lycan",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
