-- sow-mats.lua: Shadows of War merge materials, ported from
-- CoreSoWMats in refs/skua-scripts. Shared ingredient specs for
-- the Shadows of War merge shops (bots/farm/merges/deadlines,
-- shadowflame-finale, timekeep, streamwar, worlds-core,
-- mana-cradle): each material farms through its repeatable
-- turn-in quest, hunt needs read from the quest's own turn-in
-- list. Skua's EquipClass swaps (Solo/Farm) are not ported, as
-- in the other ports: fights use the equipped class, so bring
-- a solo-capable one for the boss hunts (Malgor, The Mainyu).
--
--   local Mats = require("lib.sow-mats")
--   ingredients = { ["Willpower"] = Mats.willpower }

local M = {}

-- Em-pathetic Connection (8788): Warlic's Favor x1 off Calamitous
-- Warlic, Mana Residue x8 off Frenzied Mana and Mage's Blood
-- Sample x8 off Mana-Burdened Mage, all in ruinedcrown.
M.willpower = { kind = "quest", id = 71626, quest = 8788,
    lockedHint = "complete the Ruined Crown story first",
    registerDrops = "all", needs = {
        { item = "Warlic's Favor", qty = 1, map = "ruinedcrown",
            monster = "Calamitous Warlic" },
        { item = "Mana Residue", qty = 8, map = "ruinedcrown",
            monster = "Frenzied Mana" },
        { item = "Mage's Blood Sample", qty = 8, map = "ruinedcrown",
            monster = "Mana-Burdened Mage" },
    } }

-- Janitorial Duties (8813): Gar's Resignation Letter x1 off
-- Mal-formed Gar, Mumbler Drool x8 off Mumbler and Locust Wings
-- x8 off Decaying Locust, all in timekeep.
M.garishRemnant = { kind = "quest", id = 71820, quest = 8813,
    lockedHint = "complete the Timekeep story first",
    registerDrops = "all", needs = {
        { item = "Gar's Resignation Letter", qty = 1, map = "timekeep",
            monster = "Mal-formed Gar" },
        { item = "Mumbler Drool", qty = 8, map = "timekeep",
            monster = "Mumbler" },
        { item = "Locust Wings", qty = 8, map = "timekeep",
            monster = "Decaying Locust" },
    } }

-- Timestream Medals (8814) and Mega Timestream Medals (8815):
-- Timestream Medal x5 and Mega Timestream Medal x3, both off
-- Decaying Locust in streamwar. Skua registers both quests at
-- once and kills in streamwar r3a; the Mega quest rolls Prismatic
-- Seams more often than the plain one, so both turn-ins together
-- turn every kill's medal drops into seams.
M.prismaticSeams = { kind = "quest", id = 71952,
    lockedHint = "complete the Timestream War story first",
    registerDrops = "all", quests = {
        { quest = 8814, needs = {
            { item = "Timestream Medal", qty = 5, map = "streamwar",
                cell = "r3a", pad = "Left", monster = "Decaying Locust" },
        } },
        { quest = 8815, needs = {
            { item = "Mega Timestream Medal", qty = 3, map = "streamwar",
                cell = "r3a", pad = "Left", monster = "Decaying Locust" },
        } },
    } }

-- Fallen Branches (8869): Captured Mana x8 off Frenzied Mana,
-- Armor Scrap x8 off Shadowfall Warrior and Eternal Dragon
-- Scale x1 off Eternal Dragon, all in deadlines.
M.unboundThread = { kind = "quest", id = 72743, quest = 8869,
    lockedHint = "complete the Dead Lines story first",
    registerDrops = "all", needs = {
        { item = "Captured Mana", qty = 8, map = "deadlines",
            monster = "Frenzied Mana" },
        { item = "Armor Scrap", qty = 8, map = "deadlines",
            monster = "Shadowfall Warrior" },
        { item = "Eternal Dragon Scale", qty = 1, map = "deadlines",
            monster = "Eternal Dragon" },
    } }

-- Tranquil Mediocrity (8966): Cracked Elemental Stone x14 off
-- Elemental Attempt, Crystalized Tooth x14 off Crystalized Mana
-- and Creator's Favor x1 off Mask of Tranquility, all in
-- worldscore.
M.acquiescence = { kind = "quest", id = 73825, quest = 8966,
    lockedHint = "complete the ShadowFlame story first",
    registerDrops = "all", needs = {
        { item = "Cracked Elemental Stone", qty = 14, map = "worldscore",
            monster = "Elemental Attempt" },
        { item = "Crystalized Tooth", qty = 14, map = "worldscore",
            monster = "Crystalized Mana" },
        { item = "Creator's Favor", qty = 1, map = "worldscore",
            monster = "Mask of Tranquility" },
    } }

-- Once Upon Another Time (9126): Elemental Tear x20 off Dark
-- Tainted Mana, Weathered Armor Shard x1 off Malgor and
-- Licorice Scale x1 off The Mainyu, all in manacradle.
M.elementalCore = { kind = "quest", id = 75701, quest = 9126,
    lockedHint = "complete the Mana Cradle story first",
    registerDrops = "all", needs = {
        { item = "Elemental Tear", qty = 20, map = "manacradle",
            monster = "Dark Tainted Mana" },
        { item = "Weathered Armor Shard", qty = 1, map = "manacradle",
            monster = "Malgor" },
        { item = "Licorice Scale", qty = 1, map = "manacradle",
            monster = "The Mainyu" },
    } }

return M
