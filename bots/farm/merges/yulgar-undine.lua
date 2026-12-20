--- name: Yulgar's Undine Merge
--- keywords: yulgar undine, undine merge, sunlightzone, merge, poisonous rogue, nightshade thorn assasasin, reversed blade of thorns, envenomed gauntlet, venomous rose
--- select[Item]: Poisonous Rogue, Nightshade Thorn Assasasin, Nightshade Assassin Guardian, Poisonous Thorn Wreath, Reversed Daggers of Thorns, Envenomed Gauntlet, Elven Assassin's Locks, Elven Assassin's Hair, Elven Assassin's Locks + Scarf, Elven Assassin's Scarf, Reversed Blade of Thorns, Envenomed Whip of Agony
--- input[Quantity]: number, 1

-- Yulgar's Undine Merge shop (2297 in sunlightzone). Costs come from the
-- shop row at runtime through lib.merge. Taught costs: Gold Voucher 25k
-- bought with held gold, Undine Visitor Badges off Astravian Illusion,
-- and Venomous Roses through Sea Snow Angels (9273), which pays three
-- roses for two Marine Waste off Marine Snow. A cost the script has not
-- been taught stops the buy instead of guessing. Runs the Sunlight Zone
-- story first, like Skua. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local SunlightZone = require("bots.story.age-of-ruin.03-sunlight-zone")

local function prerequisites()
    local ok, err = pcall(function() return SunlightZone.main() end)
    if not ok then
        print("YulgarUndineMerge: Sunlight Zone story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "YulgarUndineMerge",
    shop = 2297,
    map = "sunlightzone",
    defaultItem = "Poisonous Rogue",
    prerequisites = prerequisites,
    ingredients = {
        [57304] = { item = "Gold Voucher 25k", kind = "voucher", size = "25k" },
        [77995] = { item = "Undine Visitor Badge", kind = "hunt", map = "sunlightzone",
            monster = "Astravian Illusion" },
        [78267] = { item = "Venomous Rose", kind = "quest", quest = 9273,
            lockedHint = "complete 'The Sea's Commitment' first",
            registerDrops = "all", needs = {
            { item = "Marine Waste", qty = 2, map = "sunlightzone", monster = "Marine Snow" },
        } },
    },
})

if IS_MAIN then
    M.main()
end

return M
