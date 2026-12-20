--- name: Shadowflame Finale Merge
--- keywords: shadowflame finale, merge, ruinedcrown, shadowflame defender, willpower, shadows of war
--- select[Item]: ShadowFlame Defender, ShadowFlame Defender's Crest, ShadowFlame Defender's Hair, ShadowFlame Defender's Horn, ShadowFlame Defender's Horned Skull, ShadowFlame Defender's Wing, ShadowFlame Defender's Spear, Enchanted ShadowFlame Warrior, Enchanted ShadowFlame Mage, Enchanted ShadowFlame Healer, Enchanted ShadowFlame Rogue, Enchanted Rogue's Mask, Enchanted Rogue's Mortal Locks, Enchanted Rogue's Locks
--- input[Quantity]: number, 1

-- Shadowflame Finale merge shop (2156 in ruinedcrown), a port
-- of ShadowsOfWar/MergeShops/ShadowflameFinaleMerge.cs. Costs
-- come from the shop row at runtime through lib.merge. Taught
-- costs: Willpower through Em-pathetic Connection (8788,
-- lib/sow-mats), the ShadowFlame class armors off Mana-Burdened
-- Mage and the Rogue pieces off Mana-Burdened Minion in
-- ruinedcrown, and Gold Voucher 100k bought with held gold.
-- Runs the Shadows of War story through Ruined Crown (chapter
-- 16) first, the way Skua's merge gates on RuinedCrown().
-- Fights use the equipped class.

local IS_MAIN = bot.isMain()

local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")
local Mats = require("lib.sow-mats")

local function prerequisites()
    local ok, err = pcall(function() return SoWStory.through(16) end)
    if not ok then
        print("ShadowflameFinaleMerge: Shadows of War story through "
            .. "Ruined Crown did not complete: " .. tostring(err))
        return false
    end
    return true
end

local MAGE_HUNT = { map = "ruinedcrown", monster = "Mana-Burdened Mage" }
local MINION_HUNT = { map = "ruinedcrown", monster = "Mana-Burdened Minion" }

local M = require("lib.merge").create({
    label = "ShadowflameFinaleMerge",
    shop = 2156,
    map = "ruinedcrown",
    defaultItem = "ShadowFlame Defender",
    prerequisites = prerequisites,
    ingredients = {
        ["Willpower"] = Mats.willpower,
        ["ShadowFlame Warrior"] = MAGE_HUNT,
        ["ShadowFlame Mage"] = MAGE_HUNT,
        ["ShadowFlame Healer"] = MAGE_HUNT,
        ["ShadowFlame Rogue"] = MINION_HUNT,
        ["ShadowFlame Rogue's Mask"] = MINION_HUNT,
        ["ShadowFlame Rogue's Locks"] = MINION_HUNT,
        ["ShadowFlame Rogue's Mortal Locks"] = MINION_HUNT,
        ["Gold Voucher 100k"] = { kind = "voucher", id = 62749, size = "100k" },
    },
})

if IS_MAIN then
    M.main()
end

return M
