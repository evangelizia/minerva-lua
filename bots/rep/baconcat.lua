--- name: BaconCat REP
--- keywords: baconcat, rep, reputation, rank

-- BaconCat rank farm, a port of CoreFarms.BaconCatREP: two ice cream quests
-- from the sharks of the Baconcat Lair. Quest 5120 has to be open first.
-- Skua unlocks it in the storyline half of its own BaconCatREP script.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "baconcatlair", quests = {
        { id = 5112, items = { { "Moglinberry Ice Cream", 5, "Ice Cream Shark" } } },
        { id = 5120, items = { { "Shark Teeth", 10, "Ice Cream Shark" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "BaconCat REP",
        faction = "BaconCat",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
