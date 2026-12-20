--- name: Mana Cradle Merge
--- keywords: mana cradle, manacradle, merge, dragon's tear, elemental core, shadows of war
--- select[Item]: Dragon's Tear, Shadowflame Vanguard, Mana Overdrive Armet, Mana Overdrive Armet Locks, Mana Overdrive Shroud, Mana Overdriven Devastation, Mana Overdriven Spear, Mana Surge Gauntlet, Mana Surge Gauntlets, Mainyu Tail and Rune, Mainyu Wings and Rune, Mainyu Wings and Tail, Mainyu Aspects
--- input[Quantity]: number, 1

-- Mana Cradle merge shop (2242 in manacradle), a port of
-- ShadowsOfWar/MergeShops/ManaCradleMerge.cs. Costs come from
-- the shop row at runtime through lib.merge. Taught costs:
-- Willpower, Garish Remnant, Prismatic Seams, Unbound Thread,
-- Acquiescence and Elemental Core (lib/sow-mats) and the
-- Mainyu Rune/Wings/Tail drops off The Mainyu in manacradle.
-- Runs the Shadows of War story to completion first, the way
-- Skua's merge gates on CompleteCoreSoW(). Fights use the
-- equipped class, so bring a solo-capable one for The Mainyu.

local IS_MAIN = bot.isMain()

local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")
local Mats = require("lib.sow-mats")

local function prerequisites()
    local ok, err = pcall(function() return SoWStory.through(21) end)
    if not ok then
        print("ManaCradleMerge: Shadows of War story did not "
            .. "complete: " .. tostring(err))
        return false
    end
    return true
end

local MAINYU_HUNT = { map = "manacradle", monster = "The Mainyu" }

local M = require("lib.merge").create({
    label = "ManaCradleMerge",
    shop = 2242,
    map = "manacradle",
    defaultItem = "Dragon's Tear",
    prerequisites = prerequisites,
    ingredients = {
        ["Willpower"] = Mats.willpower,
        ["Garish Remnant"] = Mats.garishRemnant,
        ["Prismatic Seams"] = Mats.prismaticSeams,
        ["Unbound Thread"] = Mats.unboundThread,
        ["Acquiescence"] = Mats.acquiescence,
        ["Elemental Core"] = Mats.elementalCore,
        ["Mainyu Rune"] = MAINYU_HUNT,
        ["Mainyu Wings"] = MAINYU_HUNT,
        ["Mainyu Tail"] = MAINYU_HUNT,
    },
})

if IS_MAIN then
    M.main()
end

return M
