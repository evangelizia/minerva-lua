--- name: Bocklin Treasury Merge
--- keywords: bocklin treasury, bocklinsanctum, merge, alden liberation armor, alden battle morph, thronekeeper rune, scion regalia, king alteon armor fragment, vaughn crest, gold voucher 100k
--- select[Item]: Alden's Liberation Armor, Alden's Battle Morph, Alden's Battle Helm, Lynaria's Hammer, Lynaria's Locks, Lynaria's Visage, Castle Bocklin, Princess Brittany's Dress, Princess Brittany's Visage, Princess Brittany's Hair
--- input[Quantity]: number, 1

-- Bocklin Treasury merge shop (2578 in bocklinsanctum), a port of
-- Other/MergeShops/BocklinTreasuryMerge.cs. Costs come from the shop row at
-- runtime, the way Skua's StartBuyAllMerge reads them. Taught costs:
-- Thronekeeper's Runes through Rootless Lilies (10266, or 10267 for
-- members), Enthralling Gem Shards and Bocklin Ornaments through Die
-- Heimkehr and Anjou Fleur, King Alteon's Armor Fragments, Scion's Regalia
-- and Vaughn Crests off their bosses, Gold Voucher 100k bought with held
-- gold, and Champion Lynaria Armor and Valen's Knightly Armor merged
-- through the Grove and Armory shops. A cost the script has not been
-- taught stops the buy instead of guessing. Runs Shadowfall's Rise and the
-- full Lynaria story first, like Skua (the fragments only drop after
-- them). Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Armory = require("bots.farm.merges.bocklin-armory")
local Grove = require("bots.farm.merges.bocklin-grove")
local Lynaria = require("bots.story.lynaria.00-lynaria")
local ShadowfallRise = require("bots.story.sepulchure-saga.01-shadowfall-rise")
local Shared = require("lib.shared")
local Voucher = require("lib.gold-voucher")

local SHOP = 2578
local MAP = "bocklinsanctum"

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
    ["Thronekeeper's Rune"] = { kind = "quest", id = 92791, member = 10267, nonMember = 10266, needs = {
        { item = "Black Armorial Fleur", qty = 1, map = "bocklinsanctum", monster = "Thronekeeper" },
    } },
    ["Champion Lynaria Armor"] = { kind = "merge", id = 93590, shop = Grove },
    ["Valen's Knightly Armor"] = { kind = "merge", id = 93591, shop = Armory },
    ["King Alteon's Armor Fragment"] = { kind = "hunt", id = 93763, map = "alteonfight", monster = "King Alteon" },
    ["Enthralling Gem Shard"] = { kind = "quest", id = 93612, member = 10242, nonMember = 10240, needs = SHARD_NEEDS },
    ["Bocklin Ornament"] = { kind = "quest", id = 92886, member = 10255, nonMember = 10253, needs = ORNAMENT_NEEDS },
    ["Scion's Regalia"] = { kind = "hunt", id = 93762, map = "bocklinsanctum", monster = "Tarnished Scion" },
    ["Vaughn Crest"] = { kind = "hunt", id = 93644, map = "bocklincastle", monster = "Garde Wraith" },
    ["Gold Voucher 100k"] = { kind = "voucher", id = 62749, size = "100k" },
}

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
    print("Bocklin Treasury Merge: withdrawing " .. stored .. " " .. item .. " from the bank")
    Shared.withdrawBank(item)
end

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
        print("Bocklin Treasury Merge: already holding " .. have .. " " .. item
            .. " (target " .. quant .. ")")
        return true
    end
    local questId = engine.player.upgraded and spec.member or spec.nonMember
    local q = bot.quest(questId)
    local known, err = q.ensureKnown()
    if not known then
        print("Bocklin Treasury Merge: quest " .. questId .. " did not load: " .. tostring(err))
        return false
    end
    if not q.isUnlocked() then
        print("Bocklin Treasury Merge: quest " .. questId .. " (" .. tostring(q.data().name)
            .. ") is locked; complete the Lynaria story first")
        return false
    end
    bot.drop.add(item)
    for _, need in ipairs(spec.needs) do
        bot.drop.add(need.item)
    end
    print("Bocklin Treasury Merge: farming " .. item .. " to " .. quant
        .. " (holding " .. have .. ")")
    local stalls = 0
    while owned(item) < quant do
        local accepted, acceptErr = q.accept()
        if not accepted then
            print("Bocklin Treasury Merge: quest " .. questId .. " did not accept: "
                .. tostring(acceptErr))
            return false
        end
        for _, need in ipairs(spec.needs) do
            local ok, huntErr = Shared.huntItem(need.map, need, { timeout = false })
            if not ok then
                print("Bocklin Treasury Merge: hunt for " .. need.item .. " failed: "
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
            print("Bocklin Treasury Merge: quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        if Shared.waitFor(item, before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                print("Bocklin Treasury Merge: " .. item .. " did not arrive after turn-in, stopping at "
                    .. owned(item) .. "/" .. quant)
                return false
            end
        end
        print("Bocklin Treasury Merge: " .. item .. " " .. owned(item) .. "/" .. quant)
    end
    print("Bocklin Treasury Merge: " .. item .. " " .. owned(item)
        .. "/" .. quant .. " reached")
    return true
end

local function farmHuntItem(item, spec, quant)
    withdrawBanked(item)
    local have = owned(item)
    if have >= quant then
        print("Bocklin Treasury Merge: already holding " .. have .. " " .. item
            .. " (target " .. quant .. ")")
        return true
    end
    bot.drop.add(item)
    print("Bocklin Treasury Merge: farming " .. item .. " to " .. quant
        .. " (holding " .. have .. ")")
    local ok, err = Shared.huntMonster(spec.map, spec.monster, item, quant,
        { timeout = false })
    if not ok then
        print("Bocklin Treasury Merge: hunt for " .. item .. " failed: " .. tostring(err))
        return false
    end
    print("Bocklin Treasury Merge: " .. item .. " " .. owned(item)
        .. "/" .. quant .. " reached")
    return true
end

local function farmVoucher(item, spec, quant)
    local ok, err = Voucher.buy(spec.size, quant)
    if not ok then
        print("Bocklin Treasury Merge: could not buy " .. item .. ": " .. tostring(err))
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
        return spec.shop.buy(item, quant)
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
        print("Bocklin Treasury Merge: shop " .. SHOP .. " failed: " .. tostring(row))
        return false
    end
    if not row then
        print("Bocklin Treasury Merge: no item " .. item .. " in shop " .. SHOP)
        return false
    end
    for _, need in ipairs(row.turnin) do
        local name = nameFor(need.item_id)
        if not INGREDIENTS[name] then
            print("Bocklin Treasury Merge: don't know how to farm " .. name
                .. " needed for " .. item .. "; stopping")
            return false
        end
        if not farmIngredient(name, (need.qty or 1) * qty) then
            print("Bocklin Treasury Merge: could not farm " .. name .. " for " .. item)
            return false
        end
    end
    return true
end

function M.buy(item, qty)
    qty = math.floor(qty or 1)
    if qty < 1 then qty = 1 end
    if qty == 1 and bot.inventory.owns(item) then
        print("Bocklin Treasury Merge: already owned: " .. item)
        return true
    end
    if not prerequisites() then
        print("Bocklin Treasury Merge: not bought: " .. item)
        return false
    end
    if not farmTurnin(item, qty) then
        print("Bocklin Treasury Merge: not bought: " .. item)
        return false
    end
    local before = bot.inventory.count(item)
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, MAP):merge(item, qty)
    end)
    if not called then
        print("Bocklin Treasury Merge: shop " .. SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("Bocklin Treasury Merge: could not merge " .. item .. ": " .. tostring(err))
        return false
    end
    if not Shared.waitFor(item, before + qty, { timeout = 10000 }) then
        print("Bocklin Treasury Merge: " .. item .. " did not arrive after merging it")
        return false
    end
    print("Bocklin Treasury Merge: bought " .. item)
    return true
end

function M.main(item, qty)
    item = item or tostring(input("Item", "Alden's Liberation Armor"))
    if qty == nil then
        qty = math.floor(tonumber(input("Quantity", 1)) or 1)
    end
    print("Bocklin Treasury Merge: buying " .. item .. " x" .. qty)
    local ok = M.buy(item, qty)
    print("Bocklin Treasury Merge: " .. (ok and "done" or "not bought"))
    return ok
end

if IS_MAIN then
    M.main()
end

return M
