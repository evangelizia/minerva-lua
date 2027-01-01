--- name: Soul Essence
--- keywords: soul essence, let it burn, legion bonfire, vulcar, underworld, grrberus, soul sand, material
--- input[Quantity]: number, 1

-- Soul Essence, ported from Legion/LegionMaterials/
-- LetitBurn(SoulEssence).cs. Quest 7992 "Let it Burn" (level 65)
-- turns 1 Grrberus' Flame from Grrrberus in dagefortress and 3
-- Soul Sand into one Soul Essence (plus a choice of four Legion
-- pieces) per round. Accept needs the Legion Bonfire house item,
-- merged at Vulcar's Merge (shop 1985 in underworld) for 10,000
-- Legion Tokens and 10 Gold Voucher 500k. Reused: Soul Sand
-- (bots/farm/materials/soul-sand), the Legion Token farm, gold
-- (bots/farm/gold-farm) and vouchers (lib.gold-voucher). House
-- items land in house storage, so arrivals are polled with owns().
-- Fights with the equipped class. M.farm(qty) is exported.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local LegionToken = require("bots.farm.legion.legion-token")
local GoldFarm = require("bots.farm.gold-farm")
local Voucher = require("lib.gold-voucher")
local SoulSand = require("bots.farm.materials.soul-sand")

local ITEM = "Soul Essence"
local QUEST = 7992
local DEFAULT_QTY = 1
local MAX_QTY = 50
local BONFIRE = "Legion Bonfire"
local BONFIRE_SHOP = 1985
local BONFIRE_MAP = "underworld"
local BONFIRE_TOKENS = 10000
local BONFIRE_VOUCHERS = 10
local VOUCHER_SIZE = "500k"
local VOUCHER_GOLD = 5000000
local FLAME = "Grrberus' Flame"
local SAND = "Soul Sand"
local SAND_PER_ROUND = 3

-- Like Shared.buyAndWait, but arrivals are polled across all owned
-- locations: house items land in house storage, not the bag.
local function buyAndOwn(shopId, map, item, qty)
    qty = qty or 1
    local shop = bot.shop(shopId, map)
    local opened = pcall(function() shop:open() end)
    if opened then
        local rowOk, row = pcall(function() return shop:row(item) end)
        if rowOk and row and row.turnin then
            local stack = row.qty and row.qty > 0 and row.qty or 1
            local merges = math.ceil(qty / stack)
            for _, need in ipairs(row.turnin) do
                Shared.ensureBag(need.item_id, need.qty * merges)
            end
        end
    end
    local called, bought, err = pcall(function() return shop:buy(item, qty) end)
    if not called then
        return false, "shop " .. shopId .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    local spent = 0
    while not bot.inventory.owns(item) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(item) then
        return false, tostring(item) .. " did not arrive after buying it"
    end
    return true
end

local function ensureBonfire()
    if bot.inventory.owns(BONFIRE) then return true end
    print("SoulEssence: buying " .. BONFIRE .. " (shop " .. BONFIRE_SHOP
        .. ", " .. BONFIRE_MAP .. ")")
    if (tonumber(bot.player.gold) or 0) < VOUCHER_GOLD then
        local ok, err = GoldFarm.farm(VOUCHER_GOLD)
        if not ok then
            return false, "gold farm stopped short of " .. VOUCHER_GOLD
        end
    end
    local ok, err = Voucher.buy(VOUCHER_SIZE, BONFIRE_VOUCHERS)
    if not ok then return false, "Gold Voucher " .. VOUCHER_SIZE
        .. ": " .. tostring(err) end
    ok, err = Shared.ensureBag("Gold Voucher " .. VOUCHER_SIZE,
        BONFIRE_VOUCHERS)
    if not ok then return false, err end
    local tokens = bot.inventory.count("Legion Token")
    if tokens < BONFIRE_TOKENS then
        ok, err = LegionToken.main(BONFIRE_TOKENS)
        if not ok then
            return false, "Legion Token farm did not reach " .. BONFIRE_TOKENS
        end
    end
    ok, err = buyAndOwn(BONFIRE_SHOP, BONFIRE_MAP, BONFIRE, 1)
    if not ok then return false, BONFIRE .. ": " .. tostring(err) end
    return true
end

local function ensureFlame(q)
    if bot.inventory.count(FLAME) >= 1 then return true end
    local ok, err = Shared.huntMonster("dagefortress", "Grrrberus", FLAME, 1,
        { timeout = false, quest = q, temp = true })
    if not ok then return false, FLAME .. ": " .. tostring(err) end
    if bot.inventory.count(FLAME) < 1 then
        return false, FLAME .. " did not drop off Grrrberus"
    end
    return true
end

local function runRound(q)
    local ok, err = ensureFlame(q)
    if not ok then return false, err end
    local target = bot.inventory.count(SAND) + SAND_PER_ROUND
    ok, err = SoulSand.farm(target)
    if not ok then return false, SAND .. ": " .. tostring(err) end
    return true
end

function M.farm(qty)
    qty = math.floor(tonumber(qty) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    if qty > MAX_QTY then qty = MAX_QTY end
    if Shared.ensureBag(ITEM, qty) then return true end
    local ok, err = ensureBonfire()
    if not ok then return false, err end
    bot.drop.add({ ITEM, FLAME, SAND })
    print("SoulEssence: farming " .. qty .. " (holding "
        .. bot.inventory.count(ITEM) .. ")")
    while bot.inventory.count(ITEM) < qty do
        local q, acceptErr = Shared.acceptQuest(QUEST)
        if not q then
            return false, "quest " .. QUEST .. " did not accept: "
                .. tostring(acceptErr)
        end
        ok, err = runRound(q)
        if not ok then return false, err end
        local before = bot.inventory.count(ITEM)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if not Shared.waitFor(ITEM, before + 1, { timeout = 5000 }) then
            return false, ITEM .. " did not arrive after the turn-in"
        end
        print("SoulEssence: " .. bot.inventory.count(ITEM) .. "/" .. qty)
    end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    if qty > MAX_QTY then qty = MAX_QTY end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("SoulEssence: already have " .. have .. "/" .. qty)
        return true
    end
    print("SoulEssence: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("SoulEssence: " .. tostring(err))
        return false
    end
    print("SoulEssence: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
