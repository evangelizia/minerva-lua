--- name: Loremaster REP
--- keywords: loremaster, rep, reputation, rank

-- Loremaster rank farm, a port of CoreFarms.LoremasterREP's free-account path:
-- quest 7505 "Studying the Rogue" off the Drow of War Dwarf. Skua's member
-- route is a different ladder (7505 to rank 3, then the four Druids quests
-- with Young Void Giant), and those unlocking quests are story work this does
-- not carry, so members run the same 7505 farm here.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { quest = 7505, map = "wardwarf", items = {
        { "Poisoned Dagger", 4, "Drow Assassin" },
        { "Scroll: Opportunity's Strike", 1, "D'wain Jonsen" },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "Loremaster REP",
        faction = "Loremaster",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
