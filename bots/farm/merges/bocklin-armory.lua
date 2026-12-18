--- name: Bocklin Armory Merge
--- keywords: bocklin armory, bocklincastle, merge, valen knightly armor, golden anjou, earthvessel, bocklin ornament, monster blood, vaughn crest
--- select[Item]: Valen's Knightly Armor, Golden Anjou Knight, Golden Anjou Duke, Golden Anjou Noble, Enchanted Antlered Anjou Helm, Enchanted Regal Anjou Helm, Enchanted Anjou Helm, Enchanted Anjou Duke's Helm, Vaughn's Enchanted Sash, Enchanted Sash and Aquitaine, Enchanted Gem of Anjou, Enchanted Aquitaine, Enchanted Dual Aquitaine, EarthVessel Harpoon, EarthVessel Blade, EarthVessel Blades, EarthVessel Dagger, EarthVessel Daggers, EarthVessel Rapier, EarthVessel Rapiers, EarthVessel Kris, Dual EarthVessel Kris
--- input[Quantity]: number, 1

-- Bocklin Armory merge shop (2577 in bocklincastle), a port of
-- Other/MergeShops/BocklinArmoryMerge.cs. Costs come from the shop row at
-- runtime, the way Skua's StartBuyAllMerge reads them. Taught costs: Bocklin
-- Ornaments through Anjou Fleur (10253, or 10255 for members), Monster Blood
-- and the Forbidden EarthVessel drops off Dethrix and Headless Knight,
-- Vaughn Crests off Garde Wraith, the Anjou drops off Elder Necromancer, the
-- Chiral Valley and Aquitaine pieces merged through the Bocklin Grove
-- shop, and Gold Voucher 100k bought with held gold (StartBuyAllMerge buys
-- voucher costs itself in Skua). A cost the script has not been taught
-- stops the buy instead of guessing. Runs the Bocklin Castle story first,
-- like Skua, plus Shadowfall's Rise for Valen's Knightly Armor, which the
-- shop gates on Corrupted Light (6591). Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local CastleStory = require("bots.story.lynaria.02-bocklin-castle")
local Grove = require("bots.farm.merges.bocklin-grove")
local ShadowfallRise = require("bots.story.sepulchure-saga.01-shadowfall-rise")
local Voucher = require("lib.gold-voucher")

local SHOP = 2577
local MAP = "bocklincastle"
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
    [ORNAMENT] = { kind = "quest", id = 92886, member = 10255, nonMember = 10253, needs = ORNAMENT_NEEDS },
    ["Monster Blood"] = { kind = "hunt", id = 44209, map = "ebondungeon", monster = "Dethrix" },
    ["Vaughn Crest"] = { kind = "hunt", id = 93644, map = "bocklincastle", monster = "Garde Wraith" },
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
    INGREDIENTS[name] = { kind = "merge", id = id }
end

local INGREDIENTS_BY_ID = {}
for name, spec in pairs(INGREDIENTS) do
    if spec.id then INGREDIENTS_BY_ID[spec.id] = name end
end

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function nameKey(text)
    return tostring(text or ""):lower()
end

-- A merge spends from the bag and then the house, and the bank does not
-- count, so banked ingredients are pulled into the bag before counting.
local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function withdrawBanked(item)
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(item, "bank")
    if stored == 0 then return end
    print("Bocklin Armory Merge: withdrawing " .. stored .. " " .. item .. " from the bank")
    Shared.withdrawBank(item)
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

-- The reward choices carry the same item at several quantities; take the
-- largest stack on offer.
local function bestChoice(q, item)
    local data = q.data()
    local choices = data and data.reward_items and data.reward_items.itemsC or {}
    local bestId, bestQty
    for _, row in ipairs(choices) do
        if row.name and nameKey(row.name) == nameKey(item)
            and (bestQty == nil or (row.qty or 1) > bestQty) then
            bestId, bestQty = row.item_id, row.qty or 1
        end
    end
    return bestId
end

local function farmQuestItem(item, spec, quant)
    withdrawBanked(item)
    local have = owned(item)
    if have >= quant then
        print("Bocklin Armory Merge: already holding " .. have .. " " .. item
            .. " (target " .. quant .. ")")
        return true
    end
    local questId = engine.player.upgraded and spec.member or spec.nonMember
    local q = bot.quest(questId)
    local known, err = q.ensureKnown()
    if not known then
        print("Bocklin Armory Merge: quest " .. questId .. " did not load: " .. tostring(err))
        return false
    end
    if not q.isUnlocked() then
        print("Bocklin Armory Merge: quest " .. questId .. " (" .. tostring(q.data().name)
            .. ") is locked; complete the Bocklin Castle story first")
        return false
    end
    bot.drop.add(item)
    for _, need in ipairs(spec.needs) do
        bot.drop.add(need.item)
    end
    print("Bocklin Armory Merge: farming " .. item .. " to " .. quant
        .. " (holding " .. have .. ")")
    local stalls = 0
    while owned(item) < quant do
        local accepted, acceptErr = q.accept()
        if not accepted then
            print("Bocklin Armory Merge: quest " .. questId .. " did not accept: "
                .. tostring(acceptErr))
            return false
        end
        for _, need in ipairs(spec.needs) do
            local ok, huntErr = Shared.huntItem(need.map, need, { timeout = false })
            if not ok then
                print("Bocklin Armory Merge: hunt for " .. need.item .. " failed: "
                    .. tostring(huntErr))
                return false
            end
        end
        local before = bot.inventory.count(item)
        local turned, turnErr = Shared.turnIn(q, {
            choice = bestChoice(q, item),
            register_rewards = true,
        })
        if not turned then
            print("Bocklin Armory Merge: quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        if Shared.waitFor(item, before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                print("Bocklin Armory Merge: " .. item .. " did not arrive after turn-in, stopping at "
                    .. owned(item) .. "/" .. quant)
                return false
            end
        end
        print("Bocklin Armory Merge: " .. item .. " " .. owned(item) .. "/" .. quant)
    end
    print("Bocklin Armory Merge: " .. item .. " " .. owned(item)
        .. "/" .. quant .. " reached")
    return true
end

local function farmHuntItem(item, spec, quant)
    withdrawBanked(item)
    local have = owned(item)
    if have >= quant then
        print("Bocklin Armory Merge: already holding " .. have .. " " .. item
            .. " (target " .. quant .. ")")
        return true
    end
    bot.drop.add(item)
    print("Bocklin Armory Merge: farming " .. item .. " to " .. quant
        .. " (holding " .. have .. ")")
    local ok, err = Shared.huntMonster(spec.map, spec.monster, item, quant,
        { timeout = false })
    if not ok then
        print("Bocklin Armory Merge: hunt for " .. item .. " failed: " .. tostring(err))
        return false
    end
    print("Bocklin Armory Merge: " .. item .. " " .. owned(item)
        .. "/" .. quant .. " reached")
    return true
end

local function farmVoucher(item, spec, quant)
    local ok, err = Voucher.buy(spec.size, quant)
    if not ok then
        print("Bocklin Armory Merge: could not buy " .. item .. ": " .. tostring(err))
        return false
    end
    withdrawBanked(item)
    return owned(item) >= quant
end

local function farmIngredient(item, quant)
    local spec = INGREDIENTS[item]
    if not spec then return false end
    if spec.kind == "quest" then
        return farmQuestItem(item, spec, quant)
    elseif spec.kind == "merge" then
        return Grove.buy(item, quant)
    elseif spec.kind == "voucher" then
        return farmVoucher(item, spec, quant)
    end
    return farmHuntItem(item, spec, quant)
end

local function nameFor(itemId)
    if INGREDIENTS_BY_ID[itemId] then return INGREDIENTS_BY_ID[itemId] end
    local row = engine.inventory.lookup(itemId, "bag")
    return (row and row.name) or engine.inventory.nameOf(itemId)
        or ("item " .. itemId)
end

local function farmTurnin(item, qty)
    local shop = bot.shop(SHOP, MAP)
    local called, row = pcall(function()
        shop:open()
        return shop:row(item)
    end)
    if not called then
        print("Bocklin Armory Merge: shop " .. SHOP .. " failed: " .. tostring(row))
        return false
    end
    if not row then
        print("Bocklin Armory Merge: no item " .. item .. " in shop " .. SHOP)
        return false
    end
    for _, need in ipairs(row.turnin) do
        local name = nameFor(need.item_id)
        if not INGREDIENTS[name] then
            print("Bocklin Armory Merge: don't know how to farm " .. name
                .. " needed for " .. item .. "; stopping")
            return false
        end
        if not farmIngredient(name, (need.qty or 1) * qty) then
            print("Bocklin Armory Merge: could not farm " .. name .. " for " .. item)
            return false
        end
    end
    return true
end

function M.buy(item, qty)
    qty = math.floor(qty or 1)
    if qty < 1 then qty = 1 end
    if qty == 1 and bot.inventory.owns(item) then
        print("Bocklin Armory Merge: already owned: " .. item)
        return true
    end
    if not prerequisites(item) then
        print("Bocklin Armory Merge: not bought: " .. item)
        return false
    end
    if not farmTurnin(item, qty) then
        print("Bocklin Armory Merge: not bought: " .. item)
        return false
    end
    local before = bot.inventory.count(item)
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, MAP):merge(item, qty)
    end)
    if not called then
        print("Bocklin Armory Merge: shop " .. SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("Bocklin Armory Merge: could not merge " .. item .. ": " .. tostring(err))
        return false
    end
    if not Shared.waitFor(item, before + qty, { timeout = 10000 }) then
        print("Bocklin Armory Merge: " .. item .. " did not arrive after merging it")
        return false
    end
    print("Bocklin Armory Merge: bought " .. item)
    return true
end

function M.main(item, qty)
    item = item or tostring(input("Item", "Valen's Knightly Armor"))
    if qty == nil then
        qty = math.floor(tonumber(input("Quantity", 1)) or 1)
    end
    print("Bocklin Armory Merge: buying " .. item .. " x" .. qty)
    local ok = M.buy(item, qty)
    print("Bocklin Armory Merge: " .. (ok and "done" or "not bought"))
    return ok
end

if IS_MAIN then
    M.main()
end

return M
