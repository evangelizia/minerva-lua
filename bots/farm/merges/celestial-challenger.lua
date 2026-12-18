--- name: Celestial Challenger Merge
--- keywords: celestial challenger, merge, blessed abezeth, lumin badge, celes badge, celestial arena
--- select[Item]: Blessed Abezeth, Blessed Armored Wings Of Abezeth, Blessed Wings Of Abezeth, Burning Wings Of Abezeth, Blessed Helm of Abezeth
--- input[Quantity]: number, 1

-- Celestial Challenger merge shop (1473 in celestialarena),
-- a port of Other/MergeShops/CelestialChallengerMerge.cs.
-- Costs come from the shop row at runtime through lib.merge.
-- Badges drop off the Celestial Arena bosses (Queen of Hope
-- in celestialarenad, War Construct in celestialarenac);
-- those arena chapters are ported under
-- bots/story/queen-of-monsters/11-celestial-arena.

local IS_MAIN = bot.isMain()

local M = require("lib.merge").create({
    label = "Celestial Challenger Merge",
    shop = 1473,
    map = "celestialarena",
    defaultItem = "Blessed Abezeth",
    ingredients = {
        ["Lumin Badge"] = { map = "celestialarenad",
            monster = "Queen of Hope" },
        ["Celes Badge"] = { map = "celestialarenac",
            monster = "War Construct" },
    },
})

if IS_MAIN then
    M.main()
end

return M
