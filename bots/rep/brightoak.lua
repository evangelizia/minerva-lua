--- name: Brightoak REP
--- keywords: brightoak, rep, reputation, rank

-- Brightoak rank farm, a port of CoreFarms.BrightoakREP: every turn-in is one
-- map pickup in Elfhame, so the round walks to the room, collects the puzzle
-- and hands it straight back. The Brightoak saga has to unlock quest 4667
-- first.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "elfhame", quests = {
        { id = 4667, items = {},
          collect = { map = "elfhame", items = {
              { send = 3984, item = 32211, qty = 1 },
          } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Brightoak REP",
        faction = "Brightoak",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
