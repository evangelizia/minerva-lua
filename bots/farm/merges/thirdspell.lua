--- name: Thirdspell Merge
--- keywords: thirdspell, merge, armor of the sun, sun flare, fiery flame, solar entity
--- select[Item]: Fiery Flaring Flame, Floating Sun Flare, Loyal Sun Flare, Solar Entity, Solar Morph, Dual Fiery Flame, Fiery Ephemerite Mace, Solar Stingers, Armor of the Sun, Cape of the Sun, Helmet of the Sun, Lance of the Sun
--- input[Quantity]: number, 1

-- Thirdspell merge shop (892 in thirdspell), a port of
-- Other/MergeShops/ThirdspellMerge.cs. Costs come from the
-- shop row at runtime through lib.merge (Armor of the Sun
-- is 60 Thirdspell Tokens on the row).

local IS_MAIN = bot.isMain()

local M = require("lib.merge").create({
    label = "Thirdspell Merge",
    shop = 892,
    map = "thirdspell",
    defaultItem = "Armor of the Sun",
    ingredients = {
        ["Thirdspell Token"] = { map = "thirdspell",
            monster = "Pure Fire Elemental" },
    },
})

if IS_MAIN then
    M.main()
end

return M
