--- name: Trench Observe Merge
--- keywords: trench observe, trenchobserve, merge, deepwater drow, undine base scrip, dark elf pearl, ashray elf warden, undine's dredge
--- select[Item]: DeepWater Drow, DeepWater Top Knot, DeepWater Locks, DeepWater Top Knot and Horns, DeepWater Locks and Horns, DeepWater Corona, Bioluminescent Trident, DeepWater Sea Streams
--- input[Quantity]: number, 1

-- Trench Observe merge shop (2316 in trenchobserve), a port of
-- Other/MergeShops/TrenchObserveMerge.cs. Costs come from the shop row at
-- runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Undine Base Scrip off Infernal Illusion, Dark Elf Pearls
-- through Undine's Dredge (9339), and the Ashray Elf pieces merged through
-- the Abyssal Zone shop. A cost the script has not been taught stops the
-- buy instead of guessing. Runs the Deep Water story first, like Skua.
-- Fights with the equipped class.

local IS_MAIN = bot.isMain()

local Abyssal = require("bots.farm.merges.abyssal-zone")
local DeepWater = require("bots.story.age-of-ruin.08-deep-water")

local function prerequisites()
    local ok, err = pcall(function() return DeepWater.main() end)
    if not ok then
        print("Trench Observe Merge: Deep Water story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local INGREDIENTS = {
    [77994] = { item = "Undine Base Scrip", kind = "hunt", map = "sunlightzone",
        monster = "Infernal Illusion" },
    [79048] = { item = "Dark Elf Pearl", kind = "quest", quest = 9339,
        lockedHint = "complete the Deep Water story first", needs = {
        { item = "Noelle's Brooch", qty = 1, map = "trenchobserve", monster = "Lady Noelle" },
        { item = "Green Sea Jelly", qty = 2, map = "trenchobserve", monster = "Sea Spirit" },
        { item = "Elf Adipocere", qty = 1, map = "trenchobserve", monster = "Necro Adipocere" },
    } },
}

-- Ashray Elf pieces this shop turns in, merged through the Abyssal Zone shop.
for name, id in pairs({
    ["Ashray Elf Warden"] = 67431, ["Ashray Elf Top Knot"] = 67432,
    ["Ashray Elf Locks"] = 67433, ["Ashray Top Knot and Horns"] = 67434,
    ["Ashray Locks and Horns"] = 67435, ["Coastal Corona"] = 67436,
    ["Golden Ashray Trident"] = 67438, ["Dancer's Sea Streams"] = 67439,
}) do
    INGREDIENTS[name] = { kind = "merge", id = id, shop = Abyssal }
end

local M = require("lib.merge").create({
    label = "Trench Observe Merge",
    shop = 2316,
    map = "trenchobserve",
    defaultItem = "DeepWater Drow",
    prerequisites = prerequisites,
    ingredients = INGREDIENTS,
})

if IS_MAIN then
    M.main()
end

return M
