--- name: CraggleRock Merge
--- keywords: cragglerock, craggle rock, merge, skinwalker, void skinwalker, tribal skinwalker, empowered voidstone, ice diamond, dark bloodstone, butterfly sapphire, understone, rainbow moonstone
--- select[Item]: SkinWalker Warrior, SkinWalker Druid, Void SkinWalker, Void SkinWalker Fiend, SkinWalker's Female Morph, SkinWalker's Male Morph, SkinWalker's Female Horns, SkinWalker's Male Horns, SkinWalker's Void Helm, Void SkinWalker's Horns, Void SkinWalker's Morph, SkinWalker Fiend's Morph, Tribal SkinWalker's Morph, Tribal SkinWalker's Horns, Tribal SkinWalker's Spiked Wrap, Tribal SkinWalker's Wrap, Tribal SkinWalker's Tail, Tribal SkinWalker's Axe, Tribal SkinWalker's Poleaxe, Tribal SkinWalker's Spear, Tribal SkinWalker's Skull Mace, Tribal SkinWalker's Staff
--- input[Quantity]: number, 1

-- CraggleRock merge shop (1819 in cragglerock), a port of
-- Other/MergeShops/CraggleRockMerge.cs. Costs come from the shop row at
-- runtime through lib.merge, the way Skua's StartBuyAllMerge reads them,
-- and each cost is one of the six Cragglerock gems, farmed through its
-- trade quest: Empowered Voidstone off Star of the Sandsea (7277), and Ice
-- Diamond, Dark Bloodstone, Butterfly Sapphire, Understone and Rainbow
-- Moonstone off their Trade quests (7279, 7281, 7287, 7289, 7291). A cost
-- the script has not been taught to farm stops the buy instead of guessing.
-- Fights with the equipped class.

local IS_MAIN = bot.isMain()

-- The gems by item id, keyed the way a shop row's turn-in names them. A need
-- with a cell is hunted in that cell; without one the dropper is found by
-- the drop table (huntStyle = "checkpoint").
local M = require("lib.merge").create({
    label = "CraggleRock Merge",
    shop = 1819,
    map = "cragglerock",
    defaultItem = "SkinWalker Warrior",
    ingredients = {
        [52567] = { item = "Empowered Voidstone", kind = "quest", quest = 7277,
            huntStyle = "checkpoint", needs = {
            { item = "Star of the Sandsea", qty = 1, map = "wanders",
                cell = "r2", pad = "Down", monster = "Kalestri Worshiper" },
        } },
        [52568] = { item = "Ice Diamond", kind = "quest", quest = 7279,
            huntStyle = "checkpoint", needs = {
            { item = "Frozen Coal", qty = 10, map = "kingcoal",
                cell = "r1", pad = "Left" },
        } },
        [52569] = { item = "Dark Bloodstone", kind = "quest", quest = 7281,
            huntStyle = "checkpoint", needs = {
            { item = "Blood Gem", qty = 10, map = "safiria", monster = "Blood Maggot" },
        } },
        [52578] = { item = "Butterfly Sapphire", kind = "quest", quest = 7287,
            huntStyle = "checkpoint", needs = {
            { item = "Butterfly Bloom", qty = 15, map = "bloodtusk",
                monster = "Trollola Plant" },
        } },
        [52579] = { item = "Understone", kind = "quest", quest = 7289,
            updateQuest = 939, huntStyle = "checkpoint", needs = {
            { item = "Fluorite Shard", qty = 10, map = "battleunderc",
                cell = "Enter", pad = "Spawn" },
        } },
        [52585] = { item = "Rainbow Moonstone", kind = "quest", quest = 7291,
            huntStyle = "checkpoint", needs = {
            { item = "Chip of Diamond", qty = 1, map = "earthstorm", monster = "Diamond Golem" },
            { item = "Chip of Emerald", qty = 1, map = "earthstorm", monster = "Emerald Golem" },
            { item = "Chip of Ruby", qty = 1, map = "earthstorm", monster = "Ruby Golem" },
            { item = "Chip of Sapphire", qty = 1, map = "earthstorm", monster = "Sapphire Golem" },
        } },
    },
})

function M.farmGem(gem, quant)
    quant = quant or 1
    if not M.farmIngredient(gem, quant) then
        return false, "could not farm " .. tostring(gem)
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
