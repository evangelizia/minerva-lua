--- name: Timekeep Merge
--- keywords: timekeep, merge, mana guardian, garish remnant, shadows of war
--- select[Item]: Mana Guardian, Mana Guardian's Horn, Mana Guardian's Helm, Mana Guardian's Morph, Mana Guardian's Rift, Mana Guardian's Orb, Mana Guardian's Spear, Mana Guardian's Hammer, Mana Guardian's Hammers
--- input[Quantity]: number, 1

-- Timekeep merge shop (2161 in timekeep), a port of
-- ShadowsOfWar/MergeShops/TimekeepMerge.cs. Costs come from
-- the shop row at runtime through lib.merge. Taught cost:
-- Garish Remnant through Janitorial Duties (8813,
-- lib/sow-mats). Runs the Shadows of War story through
-- Timekeep (chapter 17) first, the way Skua's merge gates on
-- Timekeep(). Fights use the equipped class.

local IS_MAIN = bot.isMain()

local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")
local Mats = require("lib.sow-mats")

local function prerequisites()
    local ok, err = pcall(function() return SoWStory.through(17) end)
    if not ok then
        print("TimekeepMerge: Shadows of War story through Timekeep "
            .. "did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "TimekeepMerge",
    shop = 2161,
    map = "timekeep",
    defaultItem = "Mana Guardian",
    prerequisites = prerequisites,
    ingredients = {
        ["Garish Remnant"] = Mats.garishRemnant,
    },
})

if IS_MAIN then
    M.main()
end

return M
