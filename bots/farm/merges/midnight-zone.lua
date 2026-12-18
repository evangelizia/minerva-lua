--- name: Midnight Zone Merge
--- keywords: midnight zone, midnightzone, merge, elven heritage guardian, undine base scrip, water elf pearl, sparagmos andromeda
--- select[Item]: Elven Heritage Guardian, Elven Heritage Helm, Elven Guardian Morph, Dark Forest Shawl, Silver Edged Lamenter, Silver Edged Lamenters, Elven Heritage Ranger, Elven Heritage Hood, Elven Ranger Morph, Rustic Elven Quiver, Immortal Yew Bow
--- input[Quantity]: number, 1

-- Midnight Zone merge shop (2302 in midnightzone), a port of
-- Other/MergeShops/MidnightZoneMerge.cs. Costs come from the shop row at
-- runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Undine Base Scrip off Infernal Illusion, and Water Elf
-- Pearls through Sparagmos Andromeda (9302). A cost the script has not been
-- taught stops the buy instead of guessing. Runs the Midnight Zone story
-- first, like Skua. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local MidnightZone = require("bots.story.age-of-ruin.06-midnight-zone")

local function prerequisites()
    local ok, err = pcall(function() return MidnightZone.main() end)
    if not ok then
        print("Midnight Zone Merge: Midnight Zone story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "Midnight Zone Merge",
    shop = 2302,
    map = "midnightzone",
    defaultItem = "Elven Heritage Guardian",
    prerequisites = prerequisites,
    ingredients = {
        [77994] = { item = "Undine Base Scrip", kind = "hunt", map = "sunlightzone",
            monster = "Infernal Illusion" },
        [78651] = { item = "Water Elf Pearl", kind = "quest", quest = 9302,
            lockedHint = "complete the Midnight Zone story first", needs = {
            { item = "Memory Card", qty = 1, map = "midnightzone", monster = "Sparagmos" },
            { item = "Fleshy Shadows", qty = 8, map = "midnightzone", monster = "Shadow Viscera" },
            { item = "Wraith Memento", qty = 8, map = "midnightzone", monster = "Venerated Wraith" },
        } },
    },
})

if IS_MAIN then
    M.main()
end

return M
