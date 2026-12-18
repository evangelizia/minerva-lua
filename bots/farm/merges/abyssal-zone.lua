--- name: Abyssal Zone Merge
--- keywords: abyssal zone, abyssalzone, merge, ashray elf warden, undine base scrip, water elf antler, waves of tumult, burial at sea
--- select[Item]: Enchanted Shark Diver, Enchanted Shark Suit, Enchanted Shark Hood, Enchanted Shark Hood + Locks, Enchanted Shark Hood Morph, Enchanted Shark Hood Visage, Ashray Elf Warden, Ashray Elf Top Knot, Ashray Elf Locks, Ashray Top Knot and Horns, Ashray Locks and Horns, Coastal Corona, Golden Ashray Trident, Dancer's Sea Streams
--- input[Quantity]: number, 1

-- Abyssal Zone merge shop (2304 in abyssalzone), a port of
-- Other/MergeShops/AbyssalZoneMerge.cs. Costs come from the shop row at
-- runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Undine Base Scrip off Kitefin Shark Bait, Water Elf Antlers
-- through Burial at Sea (9316), and Waves of Tumult off Blighted Water. A
-- cost the script has not been taught stops the buy instead of guessing.
-- Runs the Abyssal Zone story first, like Skua. Fights with the equipped
-- class.

local IS_MAIN = bot.isMain()

local AbyssalZone = require("bots.story.age-of-ruin.07-abyssal-zone")

local function prerequisites()
    local ok, err = pcall(function() return AbyssalZone.main() end)
    if not ok then
        print("Abyssal Zone Merge: Abyssal Zone story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "Abyssal Zone Merge",
    shop = 2304,
    map = "abyssalzone",
    defaultItem = "Ashray Elf Warden",
    prerequisites = prerequisites,
    ingredients = {
        [77994] = { item = "Undine Base Scrip", kind = "hunt", map = "abyssalzone",
            monster = "Kitefin Shark Bait" },
        [78835] = { item = "Water Elf Antler", kind = "quest", quest = 9316,
            lockedHint = "complete the Abyssal Zone story first", needs = {
            { item = "Ashray Artifacts", qty = 1, map = "abyssalzone", monster = "The Ashray" },
            { item = "Adipocere Antler", qty = 3, map = "abyssalzone", monster = "Necro Adipocere" },
            { item = "Scavenger Foam", qty = 6, map = "abyssalzone", monster = "Foam Scavenger" },
        } },
        ["Waves of Tumult"] = { kind = "hunt", map = "abyssalzone", monster = "Blighted Water" },
    },
})

if IS_MAIN then
    M.main()
end

return M
