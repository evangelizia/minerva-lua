--- name: ThunderForge REP
--- keywords: thunderforge, rep, reputation, rank

-- ThunderForge rank farm, a port of CoreFarms.ThunderForgeREP: the Deathpits
-- quests. Members get the four quest line that Rotting Darkblood feeds, free
-- accounts the two of Vestis and the darkblood. The ThunderForge saga has to
-- reach quest 2733 first.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "deathpits", quests = {
        { id = 2733, items = { { "Vestis's Chaos Eye", 1, "Wrathful Vestis" } } },
        { id = 2734, items = { { "Darkblood Femur", 15, "Rotting Darkblood" } } },
    } },
    { map = "deathpits", member = true, quests = {
        { id = 2734, items = { { "Darkblood Femur", 15, "Rotting Darkblood" } } },
        { id = 2735, items = { { "Rotstone Dagger", 1, "Rotting Darkblood" } } },
        { id = 2736, items = { { "Logash's Family Seal", 1, "Rotting Darkblood" } } },
        { id = 2737, items = { { "Slaver Drums", 1, "Rotting Darkblood" } } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "ThunderForge REP",
        faction = "ThunderForge",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
