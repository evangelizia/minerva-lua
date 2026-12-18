--- name: Dreadrock REP
--- keywords: dreadrock, rep, reputation, rank

-- Dreadrock rank farm, a port of CoreFarms.DreadrockREP: four quests at once,
-- the longest of which wants 100 ghastly blades. Supply Run's scissors and
-- hair gel are clickables in the room (send ids 4862 and 4245 in the map
-- SWF), not monster drops; only its aprons drop.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "dreadrock", quests = {
        { id = 4862, items = {
            { "Barber Apron", 4 },
          },
          collect = { map = "dreadrock", items = {
              { send = 4862, item = 33900, qty = 6 },
              { send = 4245, item = 33901, qty = 3 },
          } } },
        { id = 4863, items = { { "Dreadrock Monster Defeated", 40 } } },
        { id = 4865, items = { { "Ghastly Dreadrock Blade", 100 } } },
        { id = 4868, items = { { "Goldfish Companion", 1 } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Dreadrock REP",
        faction = "Dreadrock",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
