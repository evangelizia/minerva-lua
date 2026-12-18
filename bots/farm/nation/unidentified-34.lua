--- name: Unidentified 34
--- keywords: unidentified 34, uni 34, uni34, willpower extraction, 5258, nation, nulgath, archfiend
--- input[Quantity]: number, 300
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90
--- select[Essence source]: Supplies, Dark Makai
--- select[Totem method]: Auto, Taro's Manslayer, Voucher Item, Birthday Gift / Drone Pet

-- Willpower Extraction (5258): each turn-in consumes Unidentified 19, a
-- Totem of Nulgath, Facebreakers of Nulgath, a Shadow Lich, a Mystic
-- Tribal Sword, 5 each of Necrot, Chaoroot and Doomatter, and 50
-- Nulgath's Approval, and grants a random 1, 2, 3 or 5 Unidentified 34.
-- Ported from WillpowerExtraction.cs (Unidentified34). Facebreakers are
-- made through "Kindness" of Nulgath (3046) when missing; its Unidentified
-- 13 comes from the Unidentified 13 farm, and its Dark Crystal Shards,
-- Tainted Gems and Diamond come from spinning Supplies. Members buy
-- Unidentified 19 in Tercessuinotlim; non-members spin Supplies for it.
-- Fights with the equipped class.
--
-- M.farmUni34(quantity, opts) is exported so other scripts can farm
-- Unidentified 34 without going through the inputs; opts takes boss,
-- essenceSource and totemMethod, with the same values as the selects.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Relic = require("bots.farm.materials.relic-of-chaos")
local Supplies = require("bots.farm.nation.supplies")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Uni13 = require("bots.farm.nation.unidentified-13")

local UNI34 = "Unidentified 34"
local UNI34_MAX = 300
local QUEST = 5258
local KINDNESS_QUEST = 3046
local UNI19 = "Unidentified 19"
local UNI13 = "Unidentified 13"
local NECROT = "Necrot"
local CHAOROOT = "Chaoroot"
local DOOMATTER = "Doomatter"
local SHADOW_LICH = "Shadow Lich"
local MYSTIC_SWORD = "Mystic Tribal Sword"
local FACEBREAKERS = "Facebreakers of Nulgath"
local APPROVAL = "Nulgath's Approval"
local TOTEM = "Totem of Nulgath"

local SHADOWFALL_SHOP, SHADOWFALL_MAP = 89, "shadowfall"
local TERCESS_SHOP, TERCESS_MAP = 1951, "tercessuinotlim"
local ARCANGROVE_SHOP, ARCANGROVE_MAP = 214, "arcangrove"

local DROPS = {
    UNI34, UNI19, UNI13, NECROT, CHAOROOT, DOOMATTER, SHADOW_LICH,
    MYSTIC_SWORD, FACEBREAKERS, APPROVAL, TOTEM,
    "Golden Shadow Breaker", "Shadow Terror Axe",
    "Dark Crystal Shard", "Tainted Gem", "Diamond of Nulgath",
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ensureQuest(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if q.isAccepted() then return q end
    local accepted, err = q.accept()
    if not accepted then
        return nil, "quest " .. id .. " did not accept: " .. tostring(err)
    end
    return q
end

-- Turn-in items must be in the bag, not banked or equipped.
local function ensureBagItem(item, qty)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    local _, bankErr = Shared.withdrawBank(item)
    if bot.inventory.count(item) >= qty then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, unequipErr = bot.inventory.unequip(item)
        if not ok then
            return false, "could not unequip " .. item .. ": " .. tostring(unequipErr)
        end
        local spent = 0
        while bot.inventory.count(item) < qty and spent < 5000 do
            spent = spent + bot.wait(100)
        end
    end
    if bot.inventory.count(item) >= qty then return true end
    local have = bot.inventory.count(item)
    return false, "only " .. have .. "/" .. qty .. " " .. item
        .. " in the bag" .. (bankErr and (": " .. tostring(bankErr)) or "")
end

-- Where a stackable sits outside the bag. A stack at its 100 limit in the
-- bank or the house makes the shop refuse more, however empty the bag is.
local STACK_LIMIT = 100

local function stackWhere(item)
    bot.inventory.ensureBank()
    local parts = {}
    local maxed
    for _, scope in ipairs({ "bag", "bank", "house" }) do
        local held = bot.inventory.count(item, scope)
        parts[#parts + 1] = scope .. " " .. held
        if held >= STACK_LIMIT and scope ~= "bag" then maxed = scope end
    end
    return table.concat(parts, ", "), maxed
end

local function buyTopUp(shopId, map, item, qty)
    local before = bot.inventory.count(item)
    local ok, err = bot.shop(shopId, map):buy(item, qty)
    if not ok then
        return false, item .. " buy failed: " .. tostring(err)
    end
    local spent = 0
    while bot.inventory.count(item) == before and spent < 5000 do
        spent = spent + bot.wait(100)
    end
    if bot.inventory.count(item) == before then
        local where, maxed = stackWhere(item)
        local msg = item .. " did not arrive after buying it (" .. where .. ")"
        if maxed then
            msg = msg .. "; the " .. maxed .. " stack is at its limit, move it to the bag or reduce it first"
        end
        return false, msg
    end
    return true
end

-- Necrot, Chaoroot and Doomatter: 5 per turn-in, bought 10 at a time.
local function ensureStackable(item)
    if Shared.ensureBag(item, 5) then return true end
    -- A stack left in house storage does not count for the turn-in, and a
    -- maxed one there blocks buying more, so route it through the bank.
    if bot.inventory.count(item, "house") > 0
        and bot.inventory.bankDeposit(item) then
        local spent = 0
        while bot.inventory.count(item, "house") > 0 and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        if Shared.ensureBag(item, 5) then return true end
    end
    local where, maxed = stackWhere(item)
    if maxed then
        return false, item .. " is at its stack limit in the " .. maxed
            .. " (" .. where .. "); move it to the bag or reduce it first"
    end
    return buyTopUp(TERCESS_SHOP, TERCESS_MAP, item, 10)
end

local function ensureUni19(boss)
    if Shared.ensureBag(UNI19, 1) then return true end
    if bot.inventory.owns(UNI19) then
        return ensureBagItem(UNI19, 1)
    end
    local ok, err
    if engine.player.upgraded then
        ok, err = Shared.buyIfMissing(TERCESS_SHOP, TERCESS_MAP, UNI19)
        if not ok then return false, UNI19 .. " buy failed: " .. tostring(err) end
    else
        ok, err = Supplies.spinFor(UNI19, 1, boss)
        if not ok then return false, err end
    end
    return ensureBagItem(UNI19, 1)
end

local function ensureApproval()
    if bot.inventory.count(APPROVAL) >= 50 then return true end
    if Shared.ensureBag(APPROVAL, 50) then return true end
    bot.drop.add(APPROVAL)
    local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left",
        nil, APPROVAL, 50)
    if not ok then
        return false, "Nulgath's Approval hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(APPROVAL) < 50 then
        return false, "Nulgath's Approval did not reach 50"
    end
    return true
end

local function ensureTotem(opts)
    if bot.inventory.count(TOTEM) >= 1 then return true end
    local ok, err = Totem.farm(bot.inventory.count(TOTEM) + 1, {
        method = opts.totemMethod,
        essenceSource = opts.essenceSource,
        boss = opts.boss,
    })
    if not ok then
        return false, "Totem of Nulgath farm failed: " .. tostring(err)
    end
    return ensureBagItem(TOTEM, 1)
end

local function ensureFacebreakers(boss)
    local bagged = ensureBagItem(FACEBREAKERS, 1)
    if bagged then return true end

    local q, err = ensureQuest(KINDNESS_QUEST)
    if not q then return false, err end

    if not Shared.ensureBag(UNI13, 1) then
        local ok, uniErr = Uni13.farmUni13(1, { boss = boss })
        if not ok then return false, uniErr end
    end

    local ok, huntErr = Shared.huntMonster("citadel", "Grand Inquisitor",
        "Golden Shadow Breaker", 1)
    if not ok then
        return false, "Golden Shadow Breaker hunt failed: " .. tostring(huntErr)
    end
    ok, huntErr = Shared.huntMonster("battleundera", "Bone Terror",
        "Shadow Terror Axe", 1)
    if not ok then
        return false, "Shadow Terror Axe hunt failed: " .. tostring(huntErr)
    end

    local suppliesNeeds = {
        { item = "Dark Crystal Shard", qty = 5 },
        { item = "Tainted Gem", qty = 5 },
        { item = "Diamond of Nulgath", qty = 1 },
    }
    for _, need in ipairs(suppliesNeeds) do
        if not Shared.ensureBag(need.item, need.qty) then
            local spinOk, spinErr = Supplies.spinFor(need.item, need.qty, boss)
            if not spinOk then return false, spinErr end
        end
    end

    local bagNeeds = {
        { item = "Shadow Terror Axe", qty = 1 },
        { item = "Tainted Gem", qty = 5 },
        { item = "Dark Crystal Shard", qty = 5 },
        { item = "Golden Shadow Breaker", qty = 1 },
        { item = UNI13, qty = 1 },
        { item = "Diamond of Nulgath", qty = 1 },
    }
    for _, need in ipairs(bagNeeds) do
        local bagOk, bagErr = ensureBagItem(need.item, need.qty)
        if not bagOk then return false, bagErr end
    end

    local before = bot.inventory.count(FACEBREAKERS)
    local turned, turnErr = Shared.turnIn(q, {
        choice = FACEBREAKERS, wait_rewards = false,
    })
    if not turned then
        return false, "quest " .. KINDNESS_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not Shared.waitFor(FACEBREAKERS, before + 1, { timeout = 10000 }) then
        return false, FACEBREAKERS .. " did not arrive after quest "
            .. KINDNESS_QUEST
    end
    return true
end

-- Farms Unidentified 34 up to quantity in the bag (clamped to the 300
-- stack). Each turn-in grants a random 1, 2, 3 or 5, so the count is
-- checked before every turn-in rather than counting turn-ins.
function M.farmUni34(quantity, opts)
    opts = opts or {}
    quantity = math.floor(tonumber(quantity) or UNI34_MAX)
    if quantity < 1 then quantity = 1 end
    if quantity > UNI34_MAX then quantity = UNI34_MAX end

    local boss = opts.boss or input("Relic of Chaos boss", "Escherion")
    if not Relic.bosses[boss] then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end
    local farmOpts = {
        boss = boss,
        essenceSource = opts.essenceSource or input("Essence source", "Supplies"),
        totemMethod = opts.totemMethod or input("Totem method", "Auto"),
    }

    bot.drop.add(DROPS)

    while bot.inventory.count(UNI34) < quantity do
        local q, err = ensureQuest(QUEST)
        if not q then return false, err end

        local ok, itemErr
        ok, itemErr = Shared.buyIfMissing(SHADOWFALL_SHOP, SHADOWFALL_MAP, SHADOW_LICH)
        if not ok then
            return false, SHADOW_LICH .. " buy failed: " .. tostring(itemErr)
        end
        ok, itemErr = ensureUni19(boss)
        if not ok then return false, itemErr end
        ok, itemErr = ensureStackable(NECROT)
        if not ok then return false, itemErr end
        ok, itemErr = ensureStackable(CHAOROOT)
        if not ok then return false, itemErr end
        ok, itemErr = ensureStackable(DOOMATTER)
        if not ok then return false, itemErr end
        ok, itemErr = ensureFacebreakers(boss)
        if not ok then return false, itemErr end
        ok, itemErr = Shared.buyIfMissing(ARCANGROVE_SHOP, ARCANGROVE_MAP, MYSTIC_SWORD)
        if not ok then
            return false, MYSTIC_SWORD .. " buy failed: " .. tostring(itemErr)
        end
        ok, itemErr = ensureApproval()
        if not ok then return false, itemErr end
        ok, itemErr = ensureTotem(farmOpts)
        if not ok then return false, itemErr end

        local bagNeeds = {
            { item = UNI19, qty = 1 },
            { item = NECROT, qty = 5 },
            { item = CHAOROOT, qty = 5 },
            { item = DOOMATTER, qty = 5 },
            { item = FACEBREAKERS, qty = 1 },
            { item = MYSTIC_SWORD, qty = 1 },
            { item = SHADOW_LICH, qty = 1 },
            { item = APPROVAL, qty = 50 },
            { item = TOTEM, qty = 1 },
        }
        for _, need in ipairs(bagNeeds) do
            local bagOk, bagErr = ensureBagItem(need.item, need.qty)
            if not bagOk then return false, bagErr end
        end

        local before = bot.inventory.count(UNI34)
        local turned, turnErr = Shared.turnIn(q, { wait_rewards = false })
        if not turned then
            return false, "quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if not Shared.waitFor(UNI34, before + 1, { timeout = 10000 }) then
            return false, UNI34 .. " did not arrive after quest " .. QUEST
        end
        print("Unidentified 34: "
            .. math.min(bot.inventory.count(UNI34), quantity) .. "/" .. quantity)
        bot.wait(250)
    end
    return true
end

M.farm = M.farmUni34

function M.main()
    local quantity = math.floor(tonumber(input("Quantity", "300")) or 300)
    if quantity < 1 then quantity = 1 end
    if quantity > UNI34_MAX then quantity = UNI34_MAX end

    local have = bot.inventory.count(UNI34)
    if have >= quantity then
        print("Unidentified 34: already have " .. have .. "/" .. quantity)
        return true
    end
    print("Unidentified 34: " .. have .. "/" .. quantity)

    local ok, err = M.farmUni34(quantity)
    if not ok then
        print("Unidentified 34: " .. tostring(err))
        return false
    end
    print("Unidentified 34: done "
        .. bot.inventory.count(UNI34) .. "/" .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
