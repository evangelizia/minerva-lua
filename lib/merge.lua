-- merge.lua: generic merge-shop runner, the Lua shape of Skua's
-- StartBuyAllMerge. A merge script supplies the shop and the ingredient
-- specs it has been taught; the runner reads each row's turn-in from the
-- shop at runtime, farms every cost, and buys the row. A cost with no
-- taught spec (and no row of its own in the shop) stops the buy instead
-- of guessing.
--
--   local M = require("lib.merge").create({
--       label = "Example Merge", shop = 1819, map = "cragglerock",
--       defaultItem = "SkinWalker Warrior",
--       prerequisites = function(item) ... return true end, -- optional
--       ingredients = {
--           [52567] = { item = "Empowered Voidstone", kind = "quest",
--               quest = 7277, needs = { ... } },
--           ["Vaughn Crest"] = { kind = "hunt", id = 93644,
--               map = "bocklingrove", monster = "Garde Wraith" },
--       },
--   })
--   M.buy(item, qty, opts)  -- item name or id; opts.matsOnly farms the
--                           -- turn-ins without buying the row, opts.reserve
--                           -- {[item_id or name] = qty} holds items back
--                           -- from being spent, opts.coins allows AC rows
--   M.main(item, qty, opts) -- reads Item/Quantity inputs when not given
--   M.farmIngredient(name_or_id, quant)
--
-- Ingredients are keyed by item id or by name (a name-keyed spec may also
-- carry id =). Kinds:
--   quest   farm through a trade quest: quest id, or member/nonMember for
--           member-split quests; needs = hunt needs like Shared.huntItem's;
--           quests = { { quest = id, needs = ... }, ... } runs several
--           quests together off the same kills, each rolling its own reward;
--           optional updateQuest (chain slot to advance first),
--           lockedHint (when set, a locked quest stops with this suffix,
--           e.g. "complete the Bocklin Grove story first"),
--           registerDrops = "all" (item + needs) or "item",
--           turnin = "best" (largest-stack reward choice, rewards
--           registered), huntStyle = "checkpoint" (drop-table hunts
--           instead of Shared.huntItem), maxStalls (dry turn-ins in a
--           row before stopping; roll rewards default to 40, guaranteed
--           rewards to 3), burstMs (multi-quest specs only: cap each
--           hunt at this many ms so quests that are ready turn in
--           between bursts instead of waiting for every hunt to
--           finish; default 15000)
--   hunt    huntMonster(map, monster) to a count; cell/pad pin the cell
--   merge   buy through a merge shop: shop = <module with buy> for another
--           shop, omitted merges through this shop's own row
--   voucher buy a Gold Voucher size with held gold (size = "100k")
--   buy     buy outright from another shop: shopId, map, and id (item
--           id) or shopItemId (shop row id, when rows share a name
--           and item, like the gold and AC BattleMage Armor rows)
--   farm    farm = function(item, quant) returning true/false: anything else
-- A spec may also be such a function directly.
--
-- A turn-in with no spec still resolves through this shop: a row with no
-- turn-ins of its own is bought outright, a row with turn-ins is merged
-- first. Quantities scale by the row's stack: buying qty of a row that
-- grants qty per merge needs qty/stack merges worth of each cost.

local Shared = require("lib.shared")
local Voucher = require("lib.gold-voucher")

local M = {}

local MAX_DEPTH = 15

local function nameKey(text)
    return tostring(text or ""):lower()
end

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

function M.create(spec)
    assert(spec.shop and spec.map, "lib.merge: spec needs shop and map")
    local label = spec.label or "Merge"

    local function say(text)
        print(label .. ": " .. text)
    end

    -- Ingredient entries indexed both ways. A turn-in row carries only the
    -- item id, and a bag lookup misses an ingredient that is not held yet,
    -- so rows resolve by id first.
    local byId, byName = {}, {}
    for key, ingredient in pairs(spec.ingredients or {}) do
        if type(ingredient) == "function" then
            ingredient = { kind = "farm", farm = ingredient }
        end
        local entry = {
            spec = ingredient,
            name = ingredient.item or (type(key) == "string" and key or nil),
        }
        if type(key) == "number" then byId[key] = entry end
        if entry.name then byName[nameKey(entry.name)] = entry end
        local id = ingredient.id or (type(key) == "number" and key or nil)
        if id and not byId[id] then byId[id] = entry end
    end

    local mod = {}

    -- A merge spends from the bag and then the house, and the bank does not
    -- count, so banked ingredients are pulled into the bag before counting.
    local function owned(item)
        return bot.inventory.count(item) + bot.inventory.count(item, "house")
    end

    local function withdrawBanked(item)
        bot.inventory.ensureBank()
        local stored = bot.inventory.count(item, "bank")
        if stored == 0 then return end
        say("withdrawing " .. stored .. " " .. item .. " from the bank")
        local _, err = Shared.withdrawBank(item)
        if err then
            say("bank withdrawal of " .. tostring(item) .. " failed: "
                .. tostring(err))
        end
    end

    local function nameFor(itemId)
        local entry = byId[itemId]
        if entry and entry.name then return entry.name end
        local row = engine.inventory.lookup(itemId, "bag")
        local name = (row and row.name) or engine.inventory.nameOf(itemId)
        if not name and engine.inventory.catalog then
            -- The catalog names items the account does not hold yet, which
            -- a name-keyed spec with no id depends on.
            local def = engine.inventory.catalog[itemId]
            name = def and def.name
        end
        return name or ("item " .. itemId)
    end

    local function displayName(item)
        if type(item) == "number" then return nameFor(item) end
        return item
    end

    local function rowMatches(row, item)
        if type(item) == "number" then return row.item_id == item end
        return row.name ~= nil and nameKey(row.name) == nameKey(item)
    end

    -- Some hunts expect a chain slot moved forward first (Skua's
    -- UpdateQuest). Only move it forward.
    local function updateChain(questId)
        local ok, err = Shared.updateChain(questId)
        if err then say(err) end
        return ok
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

    local function huntNeed(need, ingredient, timeout)
        if need.cell then
            return Shared.huntInCell(need.map, need.cell, need.pad or "Left",
                need.monster, need.item, need.qty,
                { timeout = timeout or need.timeout })
        end
        if ingredient.huntStyle == "checkpoint" then
            return Shared.huntWithCheckpoint({
                map = need.map, monster = need.monster,
                item = need.item, qty = need.qty,
            }, { timeout = timeout or false })
        end
        return Shared.huntItem(need.map, need, { timeout = timeout or false })
    end

    local function farmQuestItem(item, ingredient, quant)
        withdrawBanked(item)
        local have = owned(item)
        if have >= quant then
            say("already holding " .. have .. " " .. item
                .. " (target " .. quant .. ")")
            return true
        end
        local quests = {}
        for _, entry in ipairs(ingredient.quests or { ingredient }) do
            local questId = entry.quest or ingredient.quest
                or (engine.player.upgraded and ingredient.member
                    or ingredient.nonMember)
            local q = bot.quest(questId)
            local known, err = q.ensureKnown()
            if not known then
                say("quest " .. questId .. " did not load: " .. tostring(err))
                return false
            end
            if ingredient.lockedHint and not q.isUnlocked() then
                say("quest " .. questId .. " (" .. tostring(q.data().name)
                    .. ") is locked; " .. ingredient.lockedHint)
                return false
            end
            local updateQuest = entry.updateQuest or ingredient.updateQuest
            if updateQuest then updateChain(updateQuest) end
            quests[#quests + 1] = {
                q = q,
                id = questId,
                needs = entry.needs or ingredient.needs or {},
                turnin = entry.turnin or ingredient.turnin,
                maxStalls = entry.maxStalls or ingredient.maxStalls,
            }
        end
        -- The reward itself may land on the floor instead of the bag
        -- (Dark Elf Pearl off 9339 does), so always arm pickup for the
        -- target item; wait ticks then claim it while the count is
        -- being waited on.
        bot.drop.add(item)
        if ingredient.registerDrops == "all" then
            for _, quest in ipairs(quests) do
                for _, need in ipairs(quest.needs) do
                    bot.drop.add(need.item)
                end
            end
        end
        say("farming " .. item .. " to " .. quant .. " (holding " .. have .. ")")
        -- A roll reward pays out only sometimes (Water Elf Pearl rolls
        -- at 25% off 9302): dry turn-ins are expected there, so the
        -- no-arrival stop needs a long streak. A guaranteed reward
        -- (itemsS, or the picked itemsC under turnin = "best") keeps
        -- the short stop. ingredient.maxStalls overrides either.
        local allGuaranteed = true
        local stallLimit = ingredient.maxStalls or 0
        for _, quest in ipairs(quests) do
            local rewards = quest.q.data() and quest.q.data().reward_items
            local guaranteed = false
            for _, row in ipairs((rewards and rewards.itemsS) or {}) do
                if rowMatches(row, item) then guaranteed = true end
            end
            if not guaranteed and quest.turnin == "best" then
                for _, row in ipairs((rewards and rewards.itemsC) or {}) do
                    if rowMatches(row, item) then guaranteed = true end
                end
            end
            if not guaranteed then allGuaranteed = false end
            if not ingredient.maxStalls then
                local limit = quest.maxStalls or (guaranteed and 3 or 40)
                if limit > stallLimit then stallLimit = limit end
            end
        end
        -- A roll reward lands with the turn-in reply or not at all, so
        -- the arrival wait only needs to cover that reply settling;
        -- polling the full timeout on every dry turn-in would idle
        -- most of a roll farm away.
        local rewardWaitMs = allGuaranteed and 5000 or 1000
        -- Multi-quest farms cap each hunt at a burst: a quest whose
        -- turn-in items are ready while another quest's hunt is
        -- still grinding (plain Timestream Medals at 57/5 during the
        -- Mega hunt) turns in between bursts, the way Skua's
        -- registered quests turn in mid-grind, instead of piling up
        -- unturned until every hunt finishes. A burst timeout falls
        -- through to the turn-in pass; it is not a hunt failure.
        local burstMs = nil
        if #quests > 1 then
            burstMs = ingredient.burstMs or 15000
            if burstMs <= 0 then burstMs = nil end
        end
        local stalls = 0
        while owned(item) < quant do
            for _, quest in ipairs(quests) do
                local accepted, acceptErr = quest.q.accept()
                if not accepted then
                    say("quest " .. quest.id .. " did not accept: "
                        .. tostring(acceptErr))
                    return false
                end
            end
            local burstDone = false
            for _, quest in ipairs(quests) do
                if burstDone then break end
                for _, need in ipairs(quest.needs) do
                    local ok, huntErr = huntNeed(need, ingredient, burstMs)
                    if not ok then
                        if burstMs
                            and tostring(huntErr):sub(1, 14) == "hunt timed out" then
                            burstDone = true
                            break
                        end
                        say("hunt for " .. need.item .. " failed: "
                            .. tostring(huntErr))
                        return false
                    end
                end
            end
            local before = bot.inventory.count(item)
            local turnedAny = false
            -- Turn in the last-accepted quest first so nested party quest
            -- sessions unwind in order.
            for i = #quests, 1, -1 do
                local quest = quests[i]
                -- In a burst loop a quest whose hunt is still short
                -- simply waits for the next burst; only single-quest
                -- farms treat a not-ready turn-in as a failure.
                if not burstMs or quest.q.isReady() then
                    local turned, turnErr
                    if quest.turnin == "best" then
                        turned, turnErr = Shared.turnIn(quest.q, {
                            choice = bestChoice(quest.q, item),
                            register_rewards = true,
                        })
                    else
                        Shared.registerRewards(quest.q)
                        turned, turnErr = quest.q.turnIn()
                    end
                    if not turned then
                        say("quest " .. quest.id .. " turn-in failed: "
                            .. tostring(turnErr))
                        return false
                    end
                    turnedAny = true
                end
            end
            bot.drop.pickup({ item })
            if turnedAny or not burstMs then
                if Shared.waitFor(item, before + 1,
                    { timeout = rewardWaitMs }) then
                    stalls = 0
                else
                    stalls = stalls + 1
                    if stalls >= stallLimit then
                        say(item .. " did not arrive after turn-in, stopping at "
                            .. owned(item) .. "/" .. quant)
                        return false
                    end
                end
            else
                bot.wait(250)
            end
            say(item .. " " .. owned(item) .. "/" .. quant)
        end
        say(item .. " " .. owned(item) .. "/" .. quant .. " reached")
        return true
    end

    local function farmHuntItem(item, ingredient, quant)
        withdrawBanked(item)
        local have = owned(item)
        if have >= quant then
            say("already holding " .. have .. " " .. item
                .. " (target " .. quant .. ")")
            return true
        end
        bot.drop.add(item)
        say("farming " .. item .. " to " .. quant .. " (holding " .. have .. ")")
        local ok, err
        if ingredient.cell then
            ok, err = Shared.huntInCell(ingredient.map, ingredient.cell,
                ingredient.pad or "Left", ingredient.monster, item, quant,
                { timeout = false })
        else
            ok, err = Shared.huntMonster(ingredient.map, ingredient.monster,
                item, quant, { timeout = false })
        end
        if not ok then
            say("hunt for " .. item .. " failed: " .. tostring(err))
            return false
        end
        say(item .. " " .. owned(item) .. "/" .. quant .. " reached")
        return true
    end

    local function farmVoucherItem(item, ingredient, quant)
        -- A merge spends from the bag and house, so banked vouchers move
        -- first: a held banked stack may already cover the row with no
        -- buying at all. Buys can also land back in the bank, so withdraw
        -- again after buying.
        withdrawBanked(item)
        if owned(item) < quant then
            local ok, err = Voucher.buy(ingredient.size, quant)
            if not ok then
                say("could not buy " .. item .. ": " .. tostring(err))
                return false
            end
            withdrawBanked(item)
        end
        if owned(item) >= quant then return true end
        say("holding " .. owned(item) .. " " .. item .. " in bag/house ("
            .. bot.inventory.count(item, "bank") .. " in bank) after buying, need "
            .. quant)
        return false
    end

    local function farmBuyItem(item, ingredient, quant, opts)
        withdrawBanked(item)
        local missing = quant - owned(item)
        if missing <= 0 then return true end
        local shop = bot.shop(ingredient.shopId, ingredient.map)
        local before = bot.inventory.count(item)
        local buyOpts = { coins = opts and opts.coins }
        local called, bought, err = pcall(function()
            if ingredient.shopItemId then
                return shop:buyShopItemId(ingredient.shopItemId, missing,
                    buyOpts)
            end
            if ingredient.id then
                return shop:buyId(ingredient.id, missing, buyOpts)
            end
            return shop:buy(item, missing, buyOpts)
        end)
        if not called then
            say("could not buy " .. item .. ": shop " .. ingredient.shopId
                .. " failed: " .. tostring(bought))
            return false
        end
        if not bought then
            say("could not buy " .. item .. ": " .. tostring(err))
            return false
        end
        if not Shared.waitFor(item, before + missing, { timeout = 10000 }) then
            say(item .. " did not arrive after buying it")
            return false
        end
        return true
    end

    local buyInternal -- forward declaration: merge ingredients recurse here

    local function farmIngredientEntry(entry, item, quant, opts, depth)
        local ingredient = entry.spec
        local kind = ingredient.kind
        if kind == "quest" then
            return farmQuestItem(item, ingredient, quant)
        elseif kind == "merge" then
            if ingredient.shop then
                return ingredient.shop.buy(item, quant, opts) ~= false
            end
            return buyInternal(item, quant, opts, depth + 1)
        elseif kind == "voucher" then
            return farmVoucherItem(item, ingredient, quant)
        elseif kind == "buy" then
            return farmBuyItem(item, ingredient, quant, opts)
        elseif kind == "farm" then
            withdrawBanked(item)
            return ingredient.farm(item, quant) ~= false
        end
        return farmHuntItem(item, ingredient, quant)
    end

    local function reserveQty(opts, itemId, itemName)
        local reserve = opts and opts.reserve
        if not reserve then return 0 end
        return reserve[itemId] or reserve[itemName]
            or reserve[nameKey(itemName)] or 0
    end

    local function subOpts(opts)
        -- A nested merge is a material of the outer buy, so matsOnly does
        -- not carry into it; reserve and coins do.
        return { reserve = opts and opts.reserve, coins = opts and opts.coins }
    end

    local function rowById(shop, itemId)
        local info = shop:info()
        if not info then return nil end
        for _, row in ipairs(info.items or {}) do
            if row.item_id == itemId then return row end
        end
        return nil
    end

    local function leafBuy(row, quant, opts)
        withdrawBanked(row.item_id)
        local missing = quant - owned(row.item_id)
        if missing <= 0 then return true end
        local shop = bot.shop(spec.shop, spec.map)
        local before = bot.inventory.count(row.item_id)
        local called, bought, err = pcall(function()
            return shop:buyId(row.item_id, missing, { coins = opts and opts.coins })
        end)
        if not called then
            say("could not buy " .. row.name .. ": shop " .. spec.shop
                .. " failed: " .. tostring(bought))
            return false
        end
        if not bought then
            say("could not buy " .. row.name .. ": " .. tostring(err))
            return false
        end
        if not Shared.waitFor(row.item_id, before + missing, { timeout = 10000 }) then
            say(row.name .. " did not arrive after buying it")
            return false
        end
        return true
    end

    -- Several rows can grant the same item under different
    -- recipes (the Arcana resources also merge from Arcana's
    -- Debris): prefer the first whose turn-ins all resolve to
    -- a taught ingredient or a same-shop row, so an unknown
    -- alternative recipe does not block a farmable one. The
    -- caller buys the picked row by shop_item_id, since the
    -- name/id lookups would re-pick the cheapest/first row.
    local function resolvableRow(shop, row)
        for _, need in ipairs(row.turnin or {}) do
            if not (byId[need.item_id]
                or byName[nameKey(nameFor(need.item_id))]
                or rowById(shop, need.item_id)) then
                return false
            end
        end
        return true
    end

    local function pickRow(shop, item, fallback)
        if not fallback or resolvableRow(shop, fallback) then
            return fallback
        end
        local info = shop:info()
        for _, row in ipairs(info and info.items or {}) do
            local match
            if type(item) == "number" then
                match = row.item_id == item
            else
                match = row.name ~= nil
                    and nameKey(row.name) == nameKey(item)
            end
            if match and resolvableRow(shop, row) then return row end
        end
        return fallback
    end

    local function farmTurnin(item, qty, opts, depth)
        local display = displayName(item)
        local shop = bot.shop(spec.shop, spec.map)
        local called, row = pcall(function()
            shop:open()
            local found
            if type(item) == "number" then
                found = rowById(shop, item) or shop:row(display)
            else
                found = shop:row(item)
            end
            if not found then return nil end
            return pickRow(shop, item, found)
        end)
        if not called then
            say("shop " .. spec.shop .. " failed: " .. tostring(row))
            return false
        end
        if not row then
            say("no item " .. display .. " in shop " .. spec.shop)
            return false
        end
        local stack = row.qty and row.qty > 0 and row.qty or 1
        local merges = math.ceil(qty / stack)
        -- Merge ingredients first: a nested merge spends shared costs (the
        -- same ornaments, shards and vouchers this row also needs), so
        -- farming direct costs first would have them spent out from under
        -- this row before its own merge.
        local ordered = {}
        for pass = 1, 2 do
            for _, need in ipairs(row.turnin or {}) do
                local entry = byId[need.item_id] or byName[nameKey(nameFor(need.item_id))]
                local isMerge
                if entry then
                    isMerge = entry.spec.kind == "merge"
                else
                    local needRow = rowById(shop, need.item_id)
                    isMerge = needRow ~= nil and #(needRow.turnin or {}) > 0
                end
                if (pass == 1) == isMerge then
                    ordered[#ordered + 1] = need
                end
            end
        end
        for _, need in ipairs(ordered) do
            local name = nameFor(need.item_id)
            local want = (need.qty or 1) * merges
                + reserveQty(opts, need.item_id, name)
            local entry = byId[need.item_id] or byName[nameKey(name)]
            local ok
            if entry then
                ok = farmIngredientEntry(entry, entry.name or name, want,
                    subOpts(opts), depth)
            else
                local needRow = rowById(shop, need.item_id)
                if needRow and #(needRow.turnin or {}) == 0 then
                    ok = leafBuy(needRow, want, opts)
                elseif needRow then
                    ok = buyInternal(needRow.item_id, want, subOpts(opts), depth + 1)
                else
                    say("don't know how to farm " .. name .. " needed for "
                        .. display .. "; stopping")
                    return false
                end
            end
            if not ok then
                say("could not farm " .. name .. " for " .. display)
                return false
            end
        end
        return true, row
    end

    buyInternal = function(item, qty, opts, depth)
        opts = opts or {}
        depth = depth or 0
        qty = math.floor(qty or 1)
        if qty < 1 then qty = 1 end
        local display = displayName(item)
        if depth > MAX_DEPTH then
            say("max merge depth reached at " .. display)
            return false
        end
        if qty == 1 and bot.inventory.owns(item) then
            if depth > 0 then withdrawBanked(item) end
            say("already owned: " .. display)
            return true
        end
        if spec.prerequisites and not spec.prerequisites(display) then
            say("not bought: " .. display)
            return false
        end
        local farmed, chosenRow = farmTurnin(item, qty, opts, depth)
        if not farmed then
            say("not bought: " .. display)
            return false
        end
        if opts.matsOnly and depth == 0 then
            say("materials farmed for " .. display .. " (not bought)")
            return true
        end
        local before = bot.inventory.count(item)
        -- Ingredient farming may have taken the account out of the
        -- shop's map (Supplies spins do), which drops the client-side
        -- shop the buy handler reads its row from; the buy then
        -- refuses silently and the arrival wait times out. Re-open
        -- here, and on the host force the client reload past the
        -- cached shop info Shop:open short-circuits on.
        local shop = bot.shop(spec.shop, spec.map)
        pcall(function() shop:open() end)
        if bot.isHost() then
            pcall(engine.call, "shop", "", { op = "open", id = spec.shop })
            engine.wait(500)
        end
        local called, bought, err = pcall(function()
            local shop = bot.shop(spec.shop, spec.map)
            if chosenRow and chosenRow.shop_item_id then
                return shop:buyShopItemId(chosenRow.shop_item_id, qty,
                    { coins = opts.coins })
            end
            if type(item) == "number" then
                return shop:buyId(item, qty, { coins = opts.coins })
            end
            return shop:buy(item, qty, { coins = opts.coins })
        end)
        if not called then
            say("shop " .. spec.shop .. " failed: " .. tostring(bought))
            return false
        end
        if not bought then
            say("could not merge " .. display .. ": " .. tostring(err))
            return false
        end
        if not Shared.waitFor(item, before + qty, { timeout = 10000 }) then
            say(display .. " did not arrive after merging it")
            return false
        end
        say("bought " .. display)
        return true
    end

    function mod.buy(item, qty, opts)
        return buyInternal(item, qty, opts, 0)
    end

    function mod.farmIngredient(nameOrId, quant)
        local entry
        if type(nameOrId) == "number" then
            entry = byId[nameOrId]
        elseif type(nameOrId) == "string" and byId[tonumber(nameOrId)] then
            entry = byId[tonumber(nameOrId)]
        else
            entry = byName[nameKey(nameOrId)]
        end
        if not entry then
            say("don't know how to farm " .. tostring(nameOrId)
                .. "; stopping")
            return false
        end
        local item = entry.name
        if not item and type(nameOrId) == "string" then item = nameOrId end
        if not item then item = nameFor(nameOrId) end
        return farmIngredientEntry(entry, item, quant or 1, {}, 0)
    end

    function mod.main(item, qty, opts)
        item = item or tostring(input("Item", spec.defaultItem))
        if qty == nil then
            qty = math.floor(tonumber(input("Quantity", 1)) or 1)
        end
        say("buying " .. item .. " x" .. qty)
        local ok = mod.buy(item, qty, opts)
        say(ok and "done" or "not bought")
        return ok
    end

    mod.spec = spec
    return mod
end

return M
