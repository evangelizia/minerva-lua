--- name: Hollowborn REP
--- keywords: hollowborn, hollowborn nation, rep, reputation, rank

-- Hollowborn rank farm, a port of CoreFarms.HollowbornREP: the Neo Tower
-- quests once the story has opened them, the Shadow Realm seeds and medallions
-- until then. Members get the legend version of the tower quest.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "shadowrealm", quests = {
        { id = 7553, items = { { "Darkseed", 8, "Gargrowl" } } },
        { id = 7555, items = { { "Shadow Medallion", 5, "Shadow Guardian" } } },
    } },
    { map = "neotower", quests = {
        { id = 9865, items = {
            { "Vindicated Blades", 1, "Vindicator Assassin" },
            { "Vindicated Chain", 1, "Vindicator BeastTamer" },
            { "Vindicated Scripture", 1, "Vindicator Priest" },
        } },
    } },
    { map = "neotower", member = true, quests = {
        { id = 10298, items = {
            { "Vindicated Blades", 1, "Vindicator Assassin" },
            { "Vindicated Chain", 1, "Vindicator BeastTamer" },
            { "Vindicated Scripture", 1, "Vindicator Priest" },
        } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Hollowborn REP",
        faction = "Hollowborn",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
