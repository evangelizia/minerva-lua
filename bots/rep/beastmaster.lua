--- name: BeastMaster REP
--- keywords: beastmaster, beast master, rep, reputation, rank

-- BeastMaster rank farm, a port of CoreFarms.BeastMasterREP, which is member
-- only: four quests stepped by reputation, each on its own pair of maps. The
-- highest one the account can take is used; minRank gates each phase on the
-- rank its quest needs to accept (3, 4 and 6), as Skua steps them.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local PHASES = {
    { map = "boxes", member = true, quests = {
        { id = 3754, items = {
            { "Beast Crate", 6, "Sneevil", "boxes" },
            { "Fish Scale", 6, "Fishwing", "pirates" },
        } },
    } },
    { map = "bamboo", member = true, minRank = 3, quests = {
        { id = 3755, items = {
            { "Secret Scroll of Beast Commanding", 7, "Tanuki", "bamboo" },
            { "Troll's Treatise on Beasts", 1, "Pine Troll", "pines" },
        } },
    } },
    { map = "mafic", member = true, minRank = 4, quests = {
        { id = 3756, items = {
            { "Living Flame Core", 6, "Living Fire", "mafic" },
            { "Mana Manipulation Orb", 5, "Mana Imp", "elemental" },
        } },
    } },
    { map = "pyramid", member = true, minRank = 6, quests = {
        { id = 3757, items = {
            { "Gleaming Gems of Containment", 16, "Golden Scarab", "pyramid" },
            { "Bright Binding of Submission", 16, "Solar Phoenix", "dreamnexus" },
        } },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "BeastMaster REP",
        faction = "BeastMaster",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
