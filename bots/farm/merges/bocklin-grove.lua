--- name: Bocklin Grove Merge
--- keywords: bocklin grove, bocklingrove, merge, champion lynaria armor, chiral valley, golden anjou, vaughn crest, enthralling gem shard, victorious golden scale, aquitaine
--- select[Item]: Champion Lynaria Armor, Chiral Valley Knight, Chiral Valley Duke, Chiral Valley Noble, Antlered Golden Anjou Helm, Regal Golden Anjou Helm, Antlered Golden Anjou Visor, Golden Anjou Visor, Anjou Duke's Helm, Vaughn's Sash and Aquitaine, Aquitaine, Dual Aquitaine
--- input[Quantity]: number, 1

-- Bocklin Grove merge shop (2576 in bocklingrove), a port of
-- Other/MergeShops/BocklinGroveMerge.cs. Costs come from the shop row at
-- runtime, the way Skua's StartBuyAllMerge reads them. Taught costs:
-- Enthralling Gem Shards through Die Heimkehr (10240, or 10242 for members),
-- Victorious' Golden Scale off Victorious, Vaughn Crests and the Anjou drops
-- off Garde Wraith and Elder Necromancer, Gold Voucher 100k bought with
-- held gold (StartBuyAllMerge buys voucher costs itself in Skua), and the
-- shop's own pieces merged first when a row turns one in. A cost the script
-- has not been taught stops the buy instead of guessing. Runs the Bocklin
-- Grove story first, like Skua, plus Shadowfall's Rise for Champion
-- Lynaria Armor, which the shop gates on Corrupted Light (6591). Fights
-- with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local GroveStory = require("bots.story.lynaria.01-bocklin-grove")
local ShadowfallRise = require("bots.story.sepulchure-saga.01-shadowfall-rise")
local Voucher = require("lib.gold-voucher")

local SHOP = 2576
local MAP = "bocklingrove"
local SHARD = "Enthralling Gem Shard"

-- Ingredient specs by item name, the names a shop row's turn-in carries.
-- Item ids are the in-game shop rows' turn-in ids (2576): a bag lookup
-- misses an ingredient that is not held yet, so rows resolve by id first.
local INGREDIENTS = {
    [SHARD] = { kind = "quest", id = 93612, member = 10242, nonMember = 10240, needs = {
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
    print("Bocklin Grove Merge: withdrawing " .. stored .. " " .. item .. " from the bank")
    Shared.withdrawBank(item)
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
        print("Bocklin Grove Merge: already holding " .. have .. " " .. item
            .. " (target " .. quant .. ")")
        return true
    end
    local questId = engine.player.upgraded and spec.member or spec.nonMember
    local q = bot.quest(questId)
    local known, err = q.ensureKnown()
    if not known then
        print("Bocklin Grove Merge: quest " .. questId .. " did not load: " .. tostring(err))
        return false
    end
    if not q.isUnlocked() then
        print("Bocklin Grove Merge: quest " .. questId .. " (" .. tostring(q.data().name)
            .. ") is locked; complete the Bocklin Grove story first")
        return false
    end
    bot.drop.add(item)
    for _, need in ipairs(spec.needs) do
        bot.drop.add(need.item)
    end
    print("Bocklin Grove Merge: farming " .. item .. " to " .. quant
        .. " (holding " .. have .. ")")
    local stalls = 0
    while owned(item) < quant do
        local accepted, acceptErr = q.accept()
        if not accepted then
            print("Bocklin Grove Merge: quest " .. questId .. " did not accept: "
                .. tostring(acceptErr))
            return false
        end
        for _, need in ipairs(spec.needs) do
            local ok, huntErr = Shared.huntItem(need.map, need, { timeout = false })
            if not ok then
                print("Bocklin Grove Merge: hunt for " .. need.item .. " failed: "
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
            print("Bocklin Grove Merge: quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        if Shared.waitFor(item, before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                print("Bocklin Grove Merge: " .. item .. " did not arrive after turn-in, stopping at "
                    .. owned(item) .. "/" .. quant)
                return false
            end
        end
        print("Bocklin Grove Merge: " .. item .. " " .. owned(item) .. "/" .. quant)
    end
    print("Bocklin Grove Merge: " .. item .. " " .. owned(item)
        .. "/" .. quant .. " reached")
    return true
end

local function farmHuntItem(item, spec, quant)
    withdrawBanked(item)
    local have = owned(item)
    if have >= quant then
        print("Bocklin Grove Merge: already holding " .. have .. " " .. item
            .. " (target " .. quant .. ")")
        return true
    end
    bot.drop.add(item)
    print("Bocklin Grove Merge: farming " .. item .. " to " .. quant
        .. " (holding " .. have .. ")")
    local ok, err = Shared.huntMonster(spec.map, spec.monster, item, quant,
        { timeout = false })
    if not ok then
        print("Bocklin Grove Merge: hunt for " .. item .. " failed: " .. tostring(err))
        return false
    end
    print("Bocklin Grove Merge: " .. item .. " " .. owned(item)
        .. "/" .. quant .. " reached")
    return true
end

local function farmVoucher(item, spec, quant)
    local ok, err = Voucher.buy(spec.size, quant)
    if not ok then
        print("Bocklin Grove Merge: could not buy " .. item .. ": " .. tostring(err))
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
        return M.buy(item, quant)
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
        print("Bocklin Grove Merge: shop " .. SHOP .. " failed: " .. tostring(row))
        return false
    end
    if not row then
        print("Bocklin Grove Merge: no item " .. item .. " in shop " .. SHOP)
        return false
    end
    for _, need in ipairs(row.turnin) do
        local name = nameFor(need.item_id)
        if not INGREDIENTS[name] then
            print("Bocklin Grove Merge: don't know how to farm " .. name
                .. " needed for " .. item .. "; stopping")
            return false
        end
        if not farmIngredient(name, (need.qty or 1) * qty) then
            print("Bocklin Grove Merge: could not farm " .. name .. " for " .. item)
            return false
        end
    end
    return true
end

function M.buy(item, qty)
    qty = math.floor(qty or 1)
    if qty < 1 then qty = 1 end
    if qty == 1 and bot.inventory.owns(item) then
        print("Bocklin Grove Merge: already owned: " .. item)
        return true
    end
    if not prerequisites(item) then
        print("Bocklin Grove Merge: not bought: " .. item)
        return false
    end
    if not farmTurnin(item, qty) then
        print("Bocklin Grove Merge: not bought: " .. item)
        return false
    end
    local before = bot.inventory.count(item)
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, MAP):merge(item, qty)
    end)
    if not called then
        print("Bocklin Grove Merge: shop " .. SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("Bocklin Grove Merge: could not merge " .. item .. ": " .. tostring(err))
        return false
    end
    if not Shared.waitFor(item, before + qty, { timeout = 10000 }) then
        print("Bocklin Grove Merge: " .. item .. " did not arrive after merging it")
        return false
    end
    print("Bocklin Grove Merge: bought " .. item)
    return true
end

function M.main(item, qty)
    item = item or tostring(input("Item", "Champion Lynaria Armor"))
    if qty == nil then
        qty = math.floor(tonumber(input("Quantity", 1)) or 1)
    end
    print("Bocklin Grove Merge: buying " .. item .. " x" .. qty)
    local ok = M.buy(item, qty)
    print("Bocklin Grove Merge: " .. (ok and "done" or "not bought"))
    return ok
end

if IS_MAIN then
    M.main()
end

return M
