--- name: Totem of Nulgath
--- keywords: totem of nulgath, totem, nulgath, nation, taro, manslayer, voucher item, spin wheel, supplies, birthday gift, drone pet
--- select[Method]: Auto, Taro's Manslayer, Voucher Item, Birthday Gift / Drone Pet
--- select[Essence source]: Supplies, Dark Makai
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90
--- input[Quantity]: number, 100

-- Taro's Manslayer (726), Voucher Item (4778), or New Worlds, New
-- Opportunities (6697/6183). Supplies (2857) supplies the voucher for 4778
-- and Essence of Nulgath when chosen as its source; it does not award Totems.
-- M.farm(quantity, opts) is exported so other scripts can farm Totems
-- without going through the inputs; opts takes method, essenceSource and
-- boss, with the same values as the selects below.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Relic = require("bots.farm.materials.relic-of-chaos")

local TOTEM = "Totem of Nulgath"
local TOTEM_MAX = 100
local ESSENCE = "Essence of Nulgath"
local TARO = "Taro's Manslayer"
local VOUCHER = "Voucher of Nulgath (non-mem)"

local SUPPLIES_QUEST = 2857
local TARO_QUEST = 726
local VOUCHER_QUEST = 4778

local PETS = {
    { item = "Bounty Hunter's Drone Pet", quest = 6183 },
    { item = "Nulgath's Birthday Gift", quest = 6697 },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ensureInBag(item, qty)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    local _, err = Shared.withdrawBank(item)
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
        .. " in the bag" .. (err and (": " .. tostring(err)) or "")
end

local function ensureQuest(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. id .. " did not load: " .. tostring(why)
    end
    return q
end

local function acceptQuest(id)
    local q, err = ensureQuest(id)
    if not q then return nil, err end
    if q.isAccepted() then return q end
    local accepted, why = q.accept()
    if not accepted then
        return nil, "quest " .. id .. " did not accept: " .. tostring(why)
    end
    return q
end

local function huntTo(map, monster, item, qty, cell, pad)
    if ensureInBag(item, qty) then return true end
    local ok, err
    if cell then
        ok, err = Shared.huntInCell(map, cell, pad or "Left", monster, item, qty)
    else
        ok, err = Shared.huntMonster(map, monster, item, qty)
    end
    if not ok then
        return false, item .. " hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(item) < qty then
        return false, item .. " did not reach " .. qty
    end
    return true
end

local function huntEssence(qty)
    return huntTo("tercessuinotlim", "Dark Makai", ESSENCE, qty, "m2", "Left")
end

local function turnInFor(q, choice, item, gain, cap)
    local before = bot.inventory.count(item)
    local ok, err = q.turnIn(choice)
    if not ok then
        return false, "quest " .. q.id .. " turn-in failed: " .. tostring(err)
    end
    local expected = before + gain
    if cap and expected > cap then expected = cap end
    if not Shared.waitFor(item, expected) then
        return false, item .. " did not arrive after quest " .. q.id
    end
    return true
end

local function waitSupplyReward(item, beforeItem)
    local spent = 0
    while bot.inventory.count(item) == beforeItem and spent < 300 do
        spent = spent + bot.wait(100)
    end
end

local function spinSupplies(item, qty, boss)
    while bot.inventory.count(item) < qty do
        local q, err = acceptQuest(SUPPLIES_QUEST)
        if not q then return false, err end
        local ok, huntErr = Relic.hunt(boss, 1)
        if not ok then return false, huntErr end
        local beforeItem = bot.inventory.count(item)
        local turned, turnErr = q.turnIn()
        if not turned then
            return false, "quest " .. SUPPLIES_QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        waitSupplyReward(item, beforeItem)
    end
    return true
end

local function ensureVoucher(boss)
    if ensureInBag(VOUCHER, 1) then return true end
    print("Totem of Nulgath: spinning Supplies for " .. VOUCHER)
    local ok, err = spinSupplies(VOUCHER, 1, boss)
    if not ok then return false, err end
    return ensureInBag(VOUCHER, 1)
end

local function ensureEssence(qty, source, boss)
    if ensureInBag(ESSENCE, qty) then return true end
    if source == "Dark Makai" then return huntEssence(qty) end
    print("Totem of Nulgath: spinning Supplies for " .. ESSENCE)
    local ok, err = spinSupplies(ESSENCE, qty, boss)
    if not ok then return false, err end
    return ensureInBag(ESSENCE, qty)
end

local function farmTaro(target, essenceSource, boss)
    while bot.inventory.count(TOTEM) < target do
        local q, err = acceptQuest(TARO_QUEST)
        if not q then return false, err end
        local essenceOk, essenceErr = ensureEssence(25, essenceSource, boss)
        if not essenceOk then return false, essenceErr end
        local taroOk, taroErr = huntTo("tercessuinotlim", "Taro Blademaster",
            TARO, 1)
        if not taroOk then return false, taroErr end
        local turned, turnErr = turnInFor(q, nil, TOTEM, 1, TOTEM_MAX)
        if not turned then return false, turnErr end
        print("Totem of Nulgath: Taro's Manslayer "
            .. bot.inventory.count(TOTEM) .. "/" .. target)
        bot.wait(250)
    end
    return true
end

local function farmVoucher(target, boss, essenceSource)
    while bot.inventory.count(TOTEM) < target do
        local voucherOk, voucherErr = ensureVoucher(boss)
        if not voucherOk then return false, voucherErr end
        local q, err = acceptQuest(VOUCHER_QUEST)
        if not q then return false, err end
        local essenceOk, essenceErr = ensureEssence(60, essenceSource, boss)
        if not essenceOk then return false, essenceErr end
        local turned, turnErr = turnInFor(q, TOTEM, TOTEM, 1, TOTEM_MAX)
        if not turned then return false, turnErr end
        print("Totem of Nulgath: Voucher Item "
            .. bot.inventory.count(TOTEM) .. "/" .. target)
        bot.wait(250)
    end
    return true
end

local function petQuest()
    for _, pet in ipairs(PETS) do
        if bot.inventory.owns(pet.item) then
            local ok, err = ensureInBag(pet.item, 1)
            if not ok then
                return nil, nil, "bring " .. pet.item .. " into the bag: "
                    .. tostring(err)
            end
            return pet.item, pet.quest
        end
    end
    return nil, nil, "no Nulgath's Birthday Gift or Bounty Hunter's Drone Pet"
end

local function farmPet(target)
    local pet, questId, petErr = petQuest()
    if not pet then return false, petErr end
    print("Totem of Nulgath: pet quest " .. questId .. " with " .. pet)
    local steps = {
        { map = "mobius", monster = "Slugfit",
            item = "Slugfit Horn", qty = 5 },
        { map = "faerie", monster = "Cyclops Warlord",
            item = "Cyclops Horn", qty = 3 },
        { map = "tercessuinotlim", cell = "m2", pad = "Top",
            monster = "Dark Makai", item = "Makai Fang", qty = 5 },
        { map = "hydra", monster = "Fire Imp",
            item = "Imp Flame", qty = 3 },
        { map = "greenguardwest", monster = "Big Bad Boar",
            item = "Wereboar Tusk", qty = 2 },
    }
    while bot.inventory.count(TOTEM) < target do
        local q, err = acceptQuest(questId)
        if not q then return false, err end
        for _, step in ipairs(steps) do
            local ok, huntErr = huntTo(step.map, step.monster, step.item,
                step.qty, step.cell, step.pad)
            if not ok then return false, huntErr end
        end
        local beforeTotem = bot.inventory.count(TOTEM)
        local beforeShard = bot.inventory.count("Dark Crystal Shard")
        local beforeDiamond = bot.inventory.count("Diamond of Nulgath")
        local turned, turnErr = q.turnIn()
        if not turned then
            return false, "quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr)
        end
        local spent = 0
        while bot.inventory.count(TOTEM) == beforeTotem
            and bot.inventory.count("Dark Crystal Shard") == beforeShard
            and bot.inventory.count("Diamond of Nulgath") == beforeDiamond
            and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        bot.wait(500)
        print("Totem of Nulgath: Birthday Gift / Drone Pet "
            .. bot.inventory.count(TOTEM) .. "/" .. target)
        bot.wait(250)
    end
    return true
end

local function autoMethod()
    for _, pet in ipairs(PETS) do
        if bot.inventory.owns(pet.item) then
            return "Birthday Gift / Drone Pet"
        end
    end
    return "Taro's Manslayer"
end

-- Farms Totems up to quantity in the bag (clamped to the 100 stack).
-- opts.method: Auto, Taro's Manslayer, Voucher Item, or
-- Birthday Gift / Drone Pet. opts.essenceSource: Supplies or Dark Makai.
-- opts.boss: a Relic of Chaos boss name, used when spinning Supplies.
function M.farm(quantity, opts)
    opts = opts or {}
    quantity = math.floor(tonumber(quantity) or TOTEM_MAX)
    if quantity < 1 then quantity = 1 end
    if quantity > TOTEM_MAX then quantity = TOTEM_MAX end

    local method = opts.method or "Auto"
    if method == "Auto" then method = autoMethod() end
    local essenceSource = opts.essenceSource or "Supplies"
    local boss = opts.boss or "Escherion"

    if bot.inventory.count(TOTEM) >= quantity then return true end
    if essenceSource ~= "Supplies" and essenceSource ~= "Dark Makai" then
        return false, "unknown Essence source: " .. essenceSource
    end
    local needsRelic = (method == "Voucher Item"
            or (method == "Taro's Manslayer" and essenceSource == "Supplies"))
    if needsRelic and not Relic.bosses[boss] then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end

    if method == "Taro's Manslayer" then
        return farmTaro(quantity, essenceSource, boss)
    elseif method == "Voucher Item" then
        return farmVoucher(quantity, boss, essenceSource)
    elseif method == "Birthday Gift / Drone Pet" then
        return farmPet(quantity)
    end
    return false, "unknown Method: " .. tostring(method)
end

function M.main()
    local quantity = math.floor(tonumber(input("Quantity", "100")) or 100)
    if quantity < 1 then quantity = 1 end
    if quantity > TOTEM_MAX then quantity = TOTEM_MAX end

    local method = input("Method", "Auto")
    if method == "Auto" then
        method = autoMethod()
        print("Totem of Nulgath: using " .. method)
    end

    local have = bot.inventory.count(TOTEM)
    if have >= quantity then
        print("Totem of Nulgath: already have " .. have .. "/" .. quantity)
        return true
    end
    print("Totem of Nulgath: " .. method .. ", " .. have .. "/" .. quantity)

    local ok, err = M.farm(quantity, {
        method = method,
        essenceSource = input("Essence source", "Supplies"),
        boss = input("Relic of Chaos boss", "Escherion"),
    })
    if not ok then
        print("Totem of Nulgath: " .. tostring(err))
        return false
    end
    print("Totem of Nulgath: done "
        .. bot.inventory.count(TOTEM) .. "/" .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
