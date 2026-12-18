--- name: Bocklin Grove Merge
--- keywords: bocklin grove, bocklingrove, merge, champion lynaria armor, chiral valley, golden anjou, vaughn crest, enthralling gem shard, victorious golden scale, aquitaine
--- select[Item]: Champion Lynaria Armor, Chiral Valley Knight, Chiral Valley Duke, Chiral Valley Noble, Antlered Golden Anjou Helm, Regal Golden Anjou Helm, Antlered Golden Anjou Visor, Golden Anjou Visor, Anjou Duke's Helm, Vaughn's Sash and Aquitaine, Aquitaine, Dual Aquitaine
--- input[Quantity]: number, 1

-- Bocklin Grove merge shop (2576 in bocklingrove), a port of
-- Other/MergeShops/BocklinGroveMerge.cs. Costs come from the shop row at
-- runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Enthralling Gem Shards through Die Heimkehr (10240, or 10242
-- for members), Victorious' Golden Scale off Victorious, Vaughn Crests and
-- the Anjou drops off Garde Wraith and Elder Necromancer, Gold Voucher 100k
-- bought with held gold (StartBuyAllMerge buys voucher costs itself in
-- Skua), and the shop's own pieces merged first when a row turns one in. A
-- cost the script has not been taught stops the buy instead of guessing.
-- Runs the Bocklin Grove story first, like Skua, plus Shadowfall's Rise for
-- Champion Lynaria Armor, which the shop gates on Corrupted Light (6591).
-- Fights with the equipped class.

local IS_MAIN = bot.isMain()

local GroveStory = require("bots.story.lynaria.01-bocklin-grove")
local ShadowfallRise = require("bots.story.sepulchure-saga.01-shadowfall-rise")

local SHARD = "Enthralling Gem Shard"

-- Ingredient specs by item name, the names a shop row's turn-in carries.
-- Item ids are the in-game shop rows' turn-in ids (2576): a bag lookup
-- misses an ingredient that is not held yet, so rows resolve by id first.
local INGREDIENTS = {
    [SHARD] = { kind = "quest", id = 93612, member = 10242, nonMember = 10240,
        lockedHint = "complete the Bocklin Grove story first",
        registerDrops = "all", turnin = "best", needs = {
        { item = "Undead's Flag", qty = 9, map = "bocklingrove", monster = "Undead Garde" },
        { item = "Wraith's Scream", qty = 6, map = "bocklingrove", monster = "Garde Wraith" },
        { item = "Necromancer's Coin", qty = 1, map = "bocklingrove", monster = "Elder Necromancer" },
    } },
    ["Victorious' Golden Scale"] = { kind = "hunt", id = 93645, map = "darkplane", monster = "Victorious" },
    ["Vaughn Crest"] = { kind = "hunt", id = 93644, map = "bocklingrove", monster = "Garde Wraith" },
    ["Golden Anjou Helm"] = { kind = "hunt", id = 93618, map = "bocklingrove", monster = "Elder Necromancer" },
    ["Vaughn's Crimson Sash"] = { kind = "hunt", id = 93622, map = "bocklingrove", monster = "Elder Necromancer" },
    ["Sheathed Aquitaine"] = { kind = "hunt", id = 93623, map = "bocklingrove", monster = "Elder Necromancer" },
    ["Gold Voucher 100k"] = { kind = "voucher", id = 62749, size = "100k" },
}

-- Pieces this shop itself merges, bought first when a row turns one in.
for name, id in pairs({
    Aquitaine = 93625, ["Chiral Valley Knight"] = 93613,
    ["Chiral Valley Noble"] = 93615, ["Regal Golden Anjou Helm"] = 93617,
    ["Golden Anjou Visor"] = 93620,
}) do
    INGREDIENTS[name] = { kind = "merge", id = id }
end

local function prerequisites(item)
    local ok, err = pcall(function() return GroveStory.main() end)
    if not ok then
        print("Bocklin Grove Merge: Bocklin Grove story did not complete: " .. tostring(err))
        return false
    end
    if item == "Champion Lynaria Armor" then
        ok, err = pcall(function() return ShadowfallRise.main() end)
        if not ok then
            print("Bocklin Grove Merge: Shadowfall's Rise did not complete: " .. tostring(err))
            return false
        end
    end
    return true
end

local M = require("lib.merge").create({
    label = "Bocklin Grove Merge",
    shop = 2576,
    map = "bocklingrove",
    defaultItem = "Champion Lynaria Armor",
    prerequisites = prerequisites,
    ingredients = INGREDIENTS,
})

if IS_MAIN then
    M.main()
end

return M
