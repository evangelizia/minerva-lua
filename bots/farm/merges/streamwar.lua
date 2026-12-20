--- name: Streamwar Merge
--- keywords: streamwar, merge, dark dragon slayer, green dragon slayer, prismatic seams, shadows of war, timestream war
--- select[Item]: Bright Mana Flame, Bright Mana Flame Guard, Bright Mana Flame Spikes, Bright Mana Flame Banner, Bright Mana Flame Sabre, Bright Mana Flame Bow, Green Dragon Slayer, Green Dragon Slayer's Sallet, Green Dragon Slayer's Winged Sallet, Green Dragon Slayer's Cloak, Green Dragon Slayer's Halberd, Dark Dragon Slayer, Dark Dragon Slayer's Sallet, Dark Dragon Slayer's Winged Sallet, Dark Dragon Slayer's Cloak, Dark Dragon Slayer's Halberd, A Fragment of the Beginning
--- input[Quantity]: number, 1

-- Streamwar merge shop (2163 in streamwar), a port of
-- ShadowsOfWar/MergeShops/StreamwarMerge.cs. Costs come from
-- the shop row at runtime through lib.merge. Taught costs:
-- Willpower, Garish Remnant and Prismatic Seams (lib/sow-mats),
-- the Avatar's Flame pieces off Second Speaker in streamwar,
-- Gold Voucher 500k bought with held gold, and Green Dragon
-- Slayer merged through this shop first when Dark Dragon
-- Slayer turns it in. Runs the Shadows of War story to
-- completion first, the way Skua's merge gates on
-- CompleteCoreSoW(). Fights use the equipped class, so bring
-- a solo-capable one for Second Speaker.

local IS_MAIN = bot.isMain()

local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")
local Mats = require("lib.sow-mats")

local function prerequisites()
    local ok, err = pcall(function() return SoWStory.through(21) end)
    if not ok then
        print("StreamwarMerge: Shadows of War story did not "
            .. "complete: " .. tostring(err))
        return false
    end
    return true
end

local FLAME_HUNT = { map = "streamwar", monster = "Second Speaker" }

local M = require("lib.merge").create({
    label = "StreamwarMerge",
    shop = 2163,
    map = "streamwar",
    defaultItem = "Dark Dragon Slayer",
    prerequisites = prerequisites,
    ingredients = {
        ["Willpower"] = Mats.willpower,
        ["Garish Remnant"] = Mats.garishRemnant,
        ["Prismatic Seams"] = Mats.prismaticSeams,
        ["Avatar's Flame"] = FLAME_HUNT,
        ["Avatar's Flame Guard"] = FLAME_HUNT,
        ["Avatar's Flame Spikes"] = FLAME_HUNT,
        ["Avatar's Flame Banners"] = FLAME_HUNT,
        ["Avatar's Flame Sabre"] = FLAME_HUNT,
        ["Avatar's Flame Bow"] = FLAME_HUNT,
        ["Green Dragon Slayer"] = { kind = "merge", id = 71827 },
        ["Gold Voucher 500k"] = { kind = "voucher", id = 61043, size = "500k" },
    },
})

if IS_MAIN then
    M.main()
end

return M
