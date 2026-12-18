--- name: Dreadrock REP
--- keywords: dreadrock, rep, reputation, rank

-- Dreadrock rank farm, a port of CoreFarms.DreadrockREP: four quests at once,
-- the longest of which wants 100 ghastly blades. Supply Run's scissors and
-- hair gel are room clickables (send ids 4862 and 4245 in the map SWF), not
-- monster drops; only its aprons drop. The scissors clickable is gated on
-- quest 4072 in the map data, so that quest is accepted alongside (and never
-- turned in here) or the server grants no scissors.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "dreadrock", quests = {
        { id = 4862, items = {
            { "Barber Apron", 4 },
          },
          collect = { map = "dreadrock", timeout = 60000, items = {
              { send = 4862, item = 33900, qty = 6 },
              { send = 4245, item = 33901, qty = 3 },
          } } },
        { id = 4863, items = { { "Dreadrock Monster Defeated", 40 } } },
        { id = 4865, items = { { "Ghastly Dreadrock Blade", 100 } } },
        { id = 4868, items = { { "Goldfish Companion", 1 } } },
        { id = 4072, items = {} },
    } },
}

function M.main(rank)
    local gate = bot.quest(4072)
    if not gate.isAccepted() and not gate.isCompleted() then
        print("Dreadrock REP: quest 4072 (A Jarring Discovery) is not accepted or completed;"
            .. " the farm accepts it when unlocked, but Barber's Scissors may not appear until it is")
    end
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
