--- name: Bocklin Armory Merge
--- keywords: bocklin armory, bocklincastle, merge, valen knightly armor, golden anjou, earthvessel, bocklin ornament, monster blood, vaughn crest
--- select[Item]: Valen's Knightly Armor, Golden Anjou Knight, Golden Anjou Duke, Golden Anjou Noble, Enchanted Antlered Anjou Helm, Enchanted Regal Anjou Helm, Enchanted Anjou Helm, Enchanted Anjou Duke's Helm, Vaughn's Enchanted Sash, Enchanted Sash and Aquitaine, Enchanted Gem of Anjou, Enchanted Aquitaine, Enchanted Dual Aquitaine, EarthVessel Harpoon, EarthVessel Blade, EarthVessel Blades, EarthVessel Dagger, EarthVessel Daggers, EarthVessel Rapier, EarthVessel Rapiers, EarthVessel Kris, Dual EarthVessel Kris
--- input[Quantity]: number, 1

-- Bocklin Armory merge shop (2577 in bocklincastle), a port of
-- Other/MergeShops/BocklinArmoryMerge.cs. Costs come from the shop row at
-- runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Bocklin Ornaments through Anjou Fleur (10253, or 10255 for
-- members), Monster Blood and the Forbidden EarthVessel drops off Dethrix
-- and Headless Knight, Vaughn Crests off Garde Wraith, the Anjou drops off
-- Elder Necromancer, the Chiral Valley and Aquitaine pieces merged through
-- the Bocklin Grove shop, and Gold Voucher 100k bought with held gold
-- (StartBuyAllMerge buys voucher costs itself in Skua). A cost the script
-- has not been taught stops the buy instead of guessing. Runs the Bocklin
-- Castle story first, like Skua, plus Shadowfall's Rise for Valen's
-- Knightly Armor, which the shop gates on Corrupted Light (6591). Fights
-- with the equipped class.

local IS_MAIN = bot.isMain()

local CastleStory = require("bots.story.lynaria.02-bocklin-castle")
local Grove = require("bots.farm.merges.bocklin-grove")
local ShadowfallRise = require("bots.story.sepulchure-saga.01-shadowfall-rise")

local ORNAMENT = "Bocklin Ornament"

local ORNAMENT_NEEDS = {
    { item = "Wreath of Aster", qty = 25, map = "bocklincastle", monster = "Faceless Ritualist" },
    { item = "Golden Anjou", qty = 1, map = "bocklincastle", monster = "Headless Knight" },
    { item = "Twisted Arms", qty = 50, map = "bocklincastle", monster = "Warped Revenant" },
}

-- Ingredient specs by item name, the names a shop row's turn-in carries.
-- Item ids are the in-game shop rows' turn-in ids (2577): a bag lookup
-- misses an ingredient that is not held yet, so rows resolve by id first.
local INGREDIENTS = {
    [ORNAMENT] = { kind = "quest", id = 92886, member = 10255, nonMember = 10253,
        lockedHint = "complete the Bocklin Castle story first",
        registerDrops = "all", turnin = "best", needs = ORNAMENT_NEEDS },
    ["Monster Blood"] = { kind = "hunt", id = 44209, map = "ebondungeon", monster = "Dethrix" },
    ["Vaughn Crest"] = { kind = "hunt", id = 93644, map = "bocklingrove", monster = "Garde Wraith" },
    ["Golden Anjou Helm"] = { kind = "hunt", id = 93618, map = "bocklingrove", monster = "Elder Necromancer" },
    ["Vaughn's Crimson Sash"] = { kind = "hunt", id = 93622, map = "bocklingrove", monster = "Elder Necromancer" },
    ["Gem of Anjou"] = { kind = "hunt", id = 93627, map = "bocklingrove", monster = "Elder Necromancer" },
    ["Forbidden EarthVessel Harpoon"] = { kind = "hunt", id = 93715, map = "bocklincastle", monster = "Headless Knight" },
    ["Forbidden EarthVessel Sword"] = { kind = "hunt", id = 93716, map = "bocklincastle", monster = "Headless Knight" },
    ["Forbidden EarthVessel Swords"] = { kind = "hunt", id = 93717, map = "bocklincastle", monster = "Headless Knight" },
    ["Forbidden EarthVessel Dagger"] = { kind = "hunt", id = 93718, map = "bocklincastle", monster = "Headless Knight" },
    ["Forbidden EarthVessel Daggers"] = { kind = "hunt", id = 93719, map = "bocklincastle", monster = "Headless Knight" },
    ["Forbidden EarthVessel Rapier"] = { kind = "hunt", id = 93720, map = "bocklincastle", monster = "Headless Knight" },
    ["Forbidden EarthVessel Rapiers"] = { kind = "hunt", id = 93721, map = "bocklincastle", monster = "Headless Knight" },
    ["Forbidden EarthVessel Kris"] = { kind = "hunt", id = 93722, map = "bocklincastle", monster = "Headless Knight" },
    ["Forbidden Dual EarthVessel Kris"] = { kind = "hunt", id = 93723, map = "bocklincastle", monster = "Headless Knight" },
    ["Gold Voucher 100k"] = { kind = "voucher", id = 62749, size = "100k" },
}

-- Pieces the Grove shop merges, forwarded to the Grove merge script.
for name, id in pairs({
    ["Chiral Valley Knight"] = 93613, ["Chiral Valley Duke"] = 93614,
    ["Chiral Valley Noble"] = 93615, ["Antlered Golden Anjou Helm"] = 93616,
    ["Regal Golden Anjou Helm"] = 93617, ["Anjou Duke's Helm"] = 93621,
    ["Vaughn's Sash and Aquitaine"] = 93624, Aquitaine = 93625,
    ["Dual Aquitaine"] = 93626,
}) do
    INGREDIENTS[name] = { kind = "merge", id = id, shop = Grove }
end

local function prerequisites(item)
    local ok, err = pcall(function() return CastleStory.main() end)
    if not ok then
        print("Bocklin Armory Merge: Bocklin Castle story did not complete: " .. tostring(err))
        return false
    end
    if item == "Valen's Knightly Armor" then
        ok, err = pcall(function() return ShadowfallRise.main() end)
        if not ok then
            print("Bocklin Armory Merge: Shadowfall's Rise did not complete: " .. tostring(err))
            return false
        end
    end
    return true
end

local M = require("lib.merge").create({
    label = "Bocklin Armory Merge",
    shop = 2577,
    map = "bocklincastle",
    defaultItem = "Valen's Knightly Armor",
    prerequisites = prerequisites,
    ingredients = INGREDIENTS,
})

if IS_MAIN then
    M.main()
end

return M
