--- name: Embersea REP
--- keywords: embersea, rep, reputation, rank

-- Embersea rank farm, a port of CoreFarms.EmberseaREP: the story method rebuilds
-- four mirrors from a Pyrewatch map pickup, the fallback kills Blazebinders in
-- Fireforge. The story one is used once it is open.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "fireforge", quests = {
        { id = 4228, items = { { "Defeated Blazebinder", 5 } } },
    } },
    { map = "pyrewatch", quests = {
        { id = 4080, items = {},
          collect = { map = "pyrewatch", items = {
              { send = 3162, item = 28575, qty = 4 },
          } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Embersea REP",
        faction = "Embersea",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
