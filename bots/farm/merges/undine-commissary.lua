--- name: Undine Commissary Merge
--- keywords: undine commissary, sunlightzone, merge, undine defence director, undine base scrip, sun zone chit, suckers for supper
--- select[Item]: Fa's Casual Ensemble, Mi's Casual Ensemble, Undine Doctor, Undine Defence Director, Undine Researcher, Fa's Clean Bob Cut, Fa's Clean Bob Cut Horn, Song's High Ponytail Glasses, Song's High Ponytail
--- input[Quantity]: number, 1

-- Undine Commissary merge shop (2288 in sunlightzone), a port of
-- Other/MergeShops/UndineCommissaryMerge.cs. Costs come from the shop row
-- at runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Undine Base Scrip off Marine Snow, and Sun Zone Chits
-- through Suckers for Supper (9252, whose turn-in takes the largest Chit
-- stack offered). A cost the script has not been taught stops the buy
-- instead of guessing. Runs the Sunlight Zone story first, like Skua.
-- Fights with the equipped class.

local IS_MAIN = bot.isMain()

local SunlightZone = require("bots.story.age-of-ruin.03-sunlight-zone")

local function prerequisites()
    local ok, err = pcall(function() return SunlightZone.main() end)
    if not ok then
        print("Undine Commissary Merge: Sunlight Zone story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "Undine Commissary Merge",
    shop = 2288,
    map = "sunlightzone",
    defaultItem = "Undine Defence Director",
    prerequisites = prerequisites,
    ingredients = {
        [77994] = { item = "Undine Base Scrip", kind = "hunt", map = "sunlightzone",
            monster = "Marine Snow" },
        [77988] = { item = "Sun Zone Chit", kind = "quest", quest = 9252,
            lockedHint = "complete the Sunlight Zone story first",
            turnin = "best", needs = {
            { item = "Marine Sample", qty = 1, map = "sunlightzone", monster = "Marine Snow" },
            { item = "Infernal Sample", qty = 10, map = "sunlightzone", monster = "Infernal Illusion" },
            { item = "Seraphic Sample", qty = 10, map = "sunlightzone", monster = "Seraphic Illusion" },
        } },
    },
})

if IS_MAIN then
    M.main()
end

return M
