--- name: Worlds Core Merge
--- keywords: worlds core, worldscore, merge, mystical devotee of mana, acquiescence, shadows of war
--- select[Item]: Mystical Devotee of Mana, Mythical Devotee's Helm, Mystical Devotee's Hair, Mystical Devotee's Locks, Mythical Devotee's Veil + Locks, Miraculous Orb Of Divination, Radiant Orb Of Clarity, Mystical Orb Of Illusions, Manifestation of Mana, Mystical Devotee's Scimitar, Mystical Devotee's Scimitars, Staff Of Miracles, Wand Of Miracles, Mystical Chakram Of Illusions, Mystical Chakrams Of Illusion
--- input[Quantity]: number, 1

-- Worlds Core merge shop (2182 in worldscore), a port of
-- ShadowsOfWar/MergeShops/WorldsCoreMerge.cs. Costs come from
-- the shop row at runtime through lib.merge. Taught costs:
-- Acquiescence, Unbound Thread and Prismatic Seams
-- (lib/sow-mats) and Gold Voucher 500k bought with held gold.
-- Runs the Shadows of War story through ShadowFlame (chapter
-- 20) first, the way Skua's merge gates on ShadowFlame().
-- Fights use the equipped class.

local IS_MAIN = bot.isMain()

local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")
local Mats = require("lib.sow-mats")

local function prerequisites()
    local ok, err = pcall(function() return SoWStory.through(20) end)
    if not ok then
        print("WorldsCoreMerge: Shadows of War story through "
            .. "ShadowFlame did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "WorldsCoreMerge",
    shop = 2182,
    map = "worldscore",
    defaultItem = "Mystical Devotee of Mana",
    prerequisites = prerequisites,
    ingredients = {
        ["Acquiescence"] = Mats.acquiescence,
        ["Unbound Thread"] = Mats.unboundThread,
        ["Prismatic Seams"] = Mats.prismaticSeams,
        ["Gold Voucher 500k"] = { kind = "voucher", id = 61043, size = "500k" },
    },
})

if IS_MAIN then
    M.main()
end

return M
