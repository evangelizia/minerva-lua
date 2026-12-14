--- name: Dreadrock REP
--- keywords: dreadrock, rep, reputation, rank

-- Dreadrock rank farm, a port of CoreFarms.DreadrockREP: four quests at once,
-- the longest of which wants 100 ghastly blades.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "dreadrock", quests = {
        { id = 4862, items = {
            { "Barber's Scissors", 6 },
            { "Bottle of Hair Gel", 3 },
            { "Barber Apron", 4 },
        } },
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
