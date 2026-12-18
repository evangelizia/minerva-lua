--- name: Bocklin Treasury Merge
--- keywords: bocklin treasury, bocklinsanctum, merge, alden liberation armor, alden battle morph, thronekeeper rune, scion regalia, king alteon armor fragment, vaughn crest, gold voucher 100k
--- select[Item]: Alden's Liberation Armor, Alden's Battle Morph, Alden's Battle Helm, Lynaria's Hammer, Lynaria's Locks, Lynaria's Visage, Castle Bocklin, Princess Brittany's Dress, Princess Brittany's Visage, Princess Brittany's Hair
--- input[Quantity]: number, 1

-- Bocklin Treasury merge shop (2578 in bocklinsanctum), a port of
-- Other/MergeShops/BocklinTreasuryMerge.cs. Costs come from the shop row at
-- runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Thronekeeper's Runes through Rootless Lilies (10266, or
-- 10267 for members), Enthralling Gem Shards and Bocklin Ornaments through
-- Die Heimkehr and Anjou Fleur, King Alteon's Armor Fragments, Scion's
-- Regalia and Vaughn Crests off their bosses, Gold Voucher 100k bought with
-- held gold, and Champion Lynaria Armor and Valen's Knightly Armor merged
-- through the Grove and Armory shops. A cost the script has not been taught
-- stops the buy instead of guessing. Runs Shadowfall's Rise and the full
-- Lynaria story first, like Skua (the fragments only drop after them).
-- Fights with the equipped class.

local IS_MAIN = bot.isMain()

local Armory = require("bots.farm.merges.bocklin-armory")
local Grove = require("bots.farm.merges.bocklin-grove")
local Lynaria = require("bots.story.lynaria.00-lynaria")
local ShadowfallRise = require("bots.story.sepulchure-saga.04-shadowfall-rise")

local SHARD_NEEDS = {
    { item = "Undead's Flag", qty = 9, map = "bocklingrove", monster = "Undead Garde" },
    { item = "Wraith's Scream", qty = 6, map = "bocklingrove", monster = "Garde Wraith" },
    { item = "Necromancer's Coin", qty = 1, map = "bocklingrove", monster = "Elder Necromancer" },
}

local ORNAMENT_NEEDS = {
    { item = "Wreath of Aster", qty = 25, map = "bocklincastle", monster = "Faceless Ritualist" },
    { item = "Golden Anjou", qty = 1, map = "bocklincastle", monster = "Headless Knight" },
    { item = "Twisted Arms", qty = 50, map = "bocklincastle", monster = "Warped Revenant" },
}

-- Ingredient specs by item name, the names a shop row's turn-in carries.
-- Item ids are the in-game shop rows' turn-in ids (2578): a bag lookup
-- misses an ingredient that is not held yet, so rows resolve by id first.
local INGREDIENTS = {
    ["Thronekeeper's Rune"] = { kind = "quest", id = 92791, member = 10267, nonMember = 10266,
        lockedHint = "complete the Lynaria story first",
        registerDrops = "all", turnin = "best", needs = {
        { item = "Black Armorial Fleur", qty = 1, map = "bocklinsanctum", monster = "Thronekeeper" },
    } },
    ["Champion Lynaria Armor"] = { kind = "merge", id = 93590, shop = Grove },
    ["Valen's Knightly Armor"] = { kind = "merge", id = 93591, shop = Armory },
    ["King Alteon's Armor Fragment"] = { kind = "hunt", id = 93763, map = "alteonfight", monster = "King Alteon" },
    ["Enthralling Gem Shard"] = { kind = "quest", id = 93612, member = 10242, nonMember = 10240,
        lockedHint = "complete the Lynaria story first",
        registerDrops = "all", turnin = "best", needs = SHARD_NEEDS },
    ["Bocklin Ornament"] = { kind = "quest", id = 92886, member = 10255, nonMember = 10253,
        lockedHint = "complete the Lynaria story first",
        registerDrops = "all", turnin = "best", needs = ORNAMENT_NEEDS },
    ["Scion's Regalia"] = { kind = "hunt", id = 93762, map = "bocklinsanctum", monster = "Tarnished Scion" },
    ["Vaughn Crest"] = { kind = "hunt", id = 93644, map = "bocklincastle", monster = "Garde Wraith" },
    ["Gold Voucher 100k"] = { kind = "voucher", id = 62749, size = "100k" },
}

local function prerequisites()
    local ok, err = pcall(function() return ShadowfallRise.main() end)
    if not ok then
        print("Bocklin Treasury Merge: Shadowfall's Rise did not complete: " .. tostring(err))
        return false
    end
    ok, err = pcall(function() return Lynaria.main() end)
    if not ok then
        print("Bocklin Treasury Merge: Lynaria story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "Bocklin Treasury Merge",
    shop = 2578,
    map = "bocklinsanctum",
    defaultItem = "Alden's Liberation Armor",
    prerequisites = prerequisites,
    ingredients = INGREDIENTS,
})

if IS_MAIN then
    M.main()
end

return M
