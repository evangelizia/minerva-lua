--- name: ChronoSpan REP
--- keywords: chronospan, rep, reputation, rank

-- ChronoSpan rank farm, a port of CoreFarms.ChronoSpanREP: the three drops
-- of quest 2204, one per monster of the Span.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 2204, map = "thespan", items = {
        { "Tin of Ghost Dust", 2, "Moglin Ghost" },
        { "8 oz Fairy Glitter", 3, "Minx Fairy" },
        { "Tog Fang", 4, "Tog" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "ChronoSpan REP",
        faction = "ChronoSpan",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
