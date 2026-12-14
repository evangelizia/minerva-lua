--- name: Swordhaven REP
--- keywords: swordhaven, rep, reputation, rank

-- Swordhaven rank farm, a port of CoreFarms.SwordhavenREP: seven quests at
-- once through the four monster types of Swordhaven Castle.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "castle", quests = {
        { id = 3065, items = {
            { "Dungeon Fiend Hair Bow", 5, "Dungeon Fiend" },
            { "Dungeon Fiend Bow Tie", 5, "Dungeon Fiend" },
        } },
        { id = 3066, items = { { "Eradicated Arachnid", 10, "Castle Spider" } } },
        { id = 3067, items = { { "Castle Wraith Defeated", 10, "Castle Wraith" } } },
        { id = 3070, items = {
            { "Castle Wraith Wool", 2, "Castle Wraith" },
            { "Gargoyle Gems", 2, "Gargoyle" },
            { "Castle Spider Silk Yarn", 2, "Castle Spider" },
            { "Dungeon Fiend Textiles", 2, "Dungeon Fiend" },
        } },
        { id = 3085, items = { { "Castle Spider Silk", 8, "Castle Spider" } } },
        { id = 3086, items = { { "Stony Plating", 6, "Gargoyle" } } },
        { id = 3087, items = { { "Jarred Wraith", 5, "Castle Wraith" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Swordhaven REP",
        faction = "Swordhaven",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
