--- name: Seaview Souvenirs Merge
--- keywords: seaview souvenirs, ashray, merge, ashray villager, treasure chest, sur-gion token, kalamari kontamination
--- select[Item]: Ashray Villager, Gold-trimmed Tricorn, Ashray Lass' Locks, Gemme Numari Bandana, Gemme Numari Bandana and Locks, Stingray Leather Sheathed Blade, Seaview Inn Mug, Seaview Inn Mugs, Ashray Pyromancer, Merchant Mariner, Ashray Mariner's Hair, Ashray Mariner's Locks, Mariner's Blazing Parrot Pal, Ashray Mariner's Hook
--- input[Quantity]: number, 1

-- Seaview Souvenirs merge shop (2273 in ashray), a port of
-- Other/MergeShops/SeaviewSouvenirsMerge.cs. Costs come from the shop row
-- at runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Treasure Chests off any monster in finalbattle r2, and
-- Sur-gion Tokens through Kalamari Kontamination (9235). A cost the script
-- has not been taught stops the buy instead of guessing. Runs the Ashray
-- Village story first, like Skua. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local AshrayVillage = require("bots.story.age-of-ruin.02-ashray-village")

local function prerequisites()
    local ok, err = pcall(function() return AshrayVillage.main() end)
    if not ok then
        print("Seaview Souvenirs Merge: Ashray Village story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "Seaview Souvenirs Merge",
    shop = 2273,
    map = "ashray",
    defaultItem = "Ashray Villager",
    prerequisites = prerequisites,
    ingredients = {
        [8940] = { item = "Treasure Chest", kind = "hunt", map = "finalbattle",
            cell = "r2", pad = "Left" },
        [77882] = { item = "Sur-gion Token", kind = "quest", quest = 9235,
            lockedHint = "complete the Ashray Village story first", needs = {
            { item = "Shark Fin", qty = 7, map = "ashray", cell = "Enter", pad = "Spawn",
                monster = "Kitefin Shark Bait" },
            { item = "Ashray Blood Sample", qty = 7, map = "ashray", cell = "r2", pad = "Left",
                monster = "Ashray Fisherman" },
            { item = "Seafoam Bubbles", qty = 1, map = "ashray", monster = "Seafoam Elemental" },
        } },
    },
})

if IS_MAIN then
    M.main()
end

return M
