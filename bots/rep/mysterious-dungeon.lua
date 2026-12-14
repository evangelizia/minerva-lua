--- name: Mysterious Dungeon REP
--- keywords: mysterious dungeon, rep, reputation, rank

-- Mysterious Dungeon rank farm, a port of CoreFarms.MysteriousDungeonREP: the
-- antique chairs of the Cursed Artifact Shop once the shop quest 5428 has been
-- opened. That one is a map pickup, not a kill, and it is one-time, so it is
-- only collected while it is still open.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "cursedshop", quests = {
        { id = 5428, items = {},
          collect = { map = "cursedshop", items = {
              { send = 4803, item = 36921, qty = 1 },
          } } },
        { id = 5429, items = { { "Antique Chair Defeated", 1, "Antique Chair" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Mysterious Dungeon REP",
        faction = "Mysterious Dungeon",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
