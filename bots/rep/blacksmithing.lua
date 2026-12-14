--- name: Blacksmithing REP
--- keywords: blacksmithing, blacksmith, rep, reputation, rank

-- Blacksmithing rank farm, the non-gold half of CoreFarms.BlacksmithingREP.
-- The last phase in the list is the one farmed, so the lost socks of Greenguard
-- are the default and the monster parts of quest 8736 are the faster route:
-- put that phase last to use it, since it grinds 75 hydra scales a turn-in.
--
-- Skua's other method is quest 8737, one Gold Voucher (500k) a turn-in bought
-- at the Alchemy Academy. That needs a gold farm to keep up and there is no
-- such bot here, so it is left out.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "hydrachallenge", quests = {
        { id = 8736, items = {
            { "Hydra Scale Piece", 75, "Hydra Head 25", "hydrachallenge" },
            { "Creature Shard", 1, "Creature Creation", "maul" },
            { "Monster Trophy", 15, "Dread Klunk", "towerofdoom" },
        } },
    } },
    { map = "greenguardeast", quests = {
        { id = 2777, items = {
            { "Furry Lost Sock", 2, "Wolf", "greenguardeast" },
            { "Slimy Lost Sock", 5, "Slime", "greenguardwest" },
        } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Blacksmithing REP",
        faction = "Blacksmithing",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
