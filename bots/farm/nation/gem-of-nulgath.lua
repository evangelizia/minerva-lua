--- name: Gem of Nulgath
--- keywords: gem of nulgath, gem, nulgath, nation, contract exchange, drudgen the assistant, voucher item, voucher of nulgath, void knight sword quest, supplies, swindle's return policy
--- select[Method]: Auto, Contract Exchange, Voucher Item, Void Knight Sword Quest, Supplies
--- select[Essence source]: Dark Makai, Supplies
--- input[Quantity]: number, 1000
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- Gem of Nulgath, a 1000-stack Nation material. Ported from
-- CoreNation.FarmGemofNulgath (GemofNulgath.cs).
--
-- Contract Exchange (870, needs Drudgen the Assistant): Unidentified 13
-- x1 and a Blade Master Rune from Shadow of Nulgath in tercessuinotlim
-- per turn-in, Gem x2 chosen. Unidentified 13s are farmed with
-- bots/farm/nation/unidentified-13.
-- Voucher Item: Totem of Nulgath (4778, needs Voucher of Nulgath
-- (non-mem) in the bag to accept; the voucher itself is not spent):
-- Essence of Nulgath x60 a turn-in, Gem x10 chosen. Essence comes
-- from Dark Makai in tercessuinotlim or from Supplies. Explicit
-- method only: Skua keeps it in VoucherItemTotemofNulgath, outside
-- FarmGemofNulgath.
-- Void Knight Sword Quest (5659/5662, needs a Ceremonial Void Knight
-- Sword): one random reward besides the guaranteed Dark Crystal Shard
-- and Diamond of Nulgath, Gem in the roll. Explicit method only: it
-- pays Gem slowly at random, where Auto's Supplies path pays chosen
-- Gem x8 through Swindle's Return Policy (7551).
-- Auto: Contract Exchange when Drudgen is in the bag, bank or
-- equipped, else Supplies
-- (Supplies.ensureMaterial: Return Policy, then the New Worlds pet
-- quest, then spinning Supplies 2857).
--
-- Skua's 45-Diamond pre-farm before Contract Exchange and its Crag
-- Supplies path (Bamblooze vs Drudgen, 609) are not ported: Unidentified
-- 13s are farmed directly here, and Crag owners can use Supplies or
-- Assisting Crag and Bamboozle (5817) for Gem x10 a turn-in.
--
-- M.farm(quantity, opts) farms up to quantity in the bag; opts takes
-- method, essenceSource and boss with the same values as the selects
-- below.
-- Fights with the equipped class, like the other Nation farms.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")

local GEM = "Gem of Nulgath"
local GEM_MAX = 1000
local GEM_PER_CONTRACT = 2
local GEM_PER_VOUCHER = 10
local UNI13 = "Unidentified 13"
local DRUDGEN = "Drudgen the Assistant"
local RUNE = "Blade Master Rune"
local ESSENCE = "Essence of Nulgath"
local ESSENCE_PER_VOUCHER = 60
local VOUCHER = "Voucher of Nulgath (non-mem)"

local CONTRACT_QUEST = 870
local VOUCHER_QUEST = 4778

local VK_QUEST = 5659
local VK_QUEST_MEMBER = 5662
local VK_SWORD = 38254
local VK_SWORD_MEMBER = 38275

local VK_REWARDS = {
    "Unidentified 13",
    "Tainted Gem",
    "Voucher of Nulgath",
    "Voucher of Nulgath (non-mem)",
    "Totem of Nulgath",
    "Gem of Nulgath",
    "Fiend Token",
    "Blood Gem of the Archfiend",
    "Dark Crystal Shard",
    "Diamond of Nulgath",
}

local VK_STEPS = {
    { map = "mobius", monster = "Slugfit", item = "Slugfit Horn", qty = 5 },
    { map = "faerie", monster = "Aracara", item = "Aracara Silk", qty = 1 },
    { map = "tercessuinotlim", cell = "m2", pad = "Left",
        monster = "Dark Makai", item = "Makai Fang", qty = 5 },
    { map = "hydra", monster = "Fire Imp", item = "Imp Flame", qty = 3 },
    { map = "battleunderc", monster = "Crystalized Jellyfish",
        item = "Aquamarine of Nulgath", qty = 3 },
}

local function nameKey(text)
    local collapsed = tostring(text or ""):gsub("%s+", " ")
    return collapsed:match("^%s*(.-)%s*$"):lower()
end

local TRACKED = {}
do
    local seen = {}
    local function add(name)
        local key = nameKey(name)
        if not seen[key] then
            seen[key] = true
            TRACKED[#TRACKED + 1] = name
        end
    end
    for _, name in ipairs(VK_REWARDS) do add(name) end
    for _, step in ipairs(VK_STEPS) do add(step.item) end
end

local function bagCounts()
    return bot.inventory.counts(TRACKED)
end

local function countOf(counts, name)
    return counts[nameKey(name)] or 0
end

local function vkRewardTotal(counts)
    local total = 0
    for _, name in ipairs(VK_REWARDS) do
        total = total + countOf(counts, name)
    end
    return total
end

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ensureInBag(item, qty)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    Shared.ensureBag(item, qty)
    if bot.inventory.count(item) >= qty then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(item)
        if not ok then
            return false, "could not unequip " .. item .. ": " .. tostring(err)
        end
        local spent = 0
        while bot.inventory.count(item) < qty and spent < 5000 do
            spent = spent + bot.wait(100)
        end
    end
    if bot.inventory.count(item) >= qty then return true end
    return false, "only " .. bot.inventory.count(item) .. "/" .. qty .. " "
        .. item .. " in the bag"
end

local function ensureNeed(step)
    if ensureInBag(step.item, step.qty) then return true end
    local ok, err
    if step.cell then
        ok, err = Shared.huntInCell(step.map, step.cell, step.pad,
            step.monster, step.item, step.qty, { timeout = step.timeout })
    else
        ok, err = Shared.huntMonster(step.map, step.monster, step.item,
            step.qty, { timeout = step.timeout })
    end
    if not ok then
        return false, step.item .. " hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(step.item) < step.qty then
        return false, step.item .. " did not reach " .. step.qty
    end
    return true
end

local function acceptQuest(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if q.isAccepted() then return q end
    local accepted, acceptErr = q.accept()
    if not accepted then
        return nil, "quest " .. id .. " did not accept: "
            .. tostring(acceptErr)
    end
    return q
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

local function farmContract(target, boss)
    local petOk, petErr = ensureInBag(DRUDGEN, 1)
    if not petOk then
        local hint = ""
        if bot.inventory.count(DRUDGEN, "house") > 0 then
            hint = " (in house storage; move Drudgen the Assistant"
                .. " to your bag or bank)"
        end
        return false, "Drudgen the Assistant required: "
            .. tostring(petErr) .. hint
    end
    bot.drop.add(GEM)
    while bot.inventory.count(GEM) < target do
        if bot.inventory.count(UNI13) < 1 then
            local ok, err = Uni13.farmUni13(3, { boss = boss })
            if not ok then
                return false, "Unidentified 13 farm failed: "
                    .. tostring(err)
            end
        end
        local q, err = acceptQuest(CONTRACT_QUEST)
        if not q then return false, err end
        local hunted, huntErr = Shared.huntInCell(
            "tercessuinotlim", "m4", "Top", "Shadow of Nulgath", RUNE, 1,
            { quest = q })
        if not hunted then return false, huntErr end
        local turned, turnErr = turnInFor(q, GEM, GEM, GEM_PER_CONTRACT,
            GEM_MAX)
        if not turned then return false, turnErr end
        print("Gem of Nulgath: Contract Exchange "
            .. bot.inventory.count(GEM) .. "/" .. target)
        bot.wait(250)
    end
    return true
end

local function ensureVoucher(boss)
    if ensureInBag(VOUCHER, 1) then return true end
    print("Gem of Nulgath: farming " .. VOUCHER)
    local ok, err = Supplies.ensureMaterial(VOUCHER, 1, boss)
    if not ok then return false, err end
    return ensureInBag(VOUCHER, 1)
end

local function ensureEssence(source, boss)
    if ensureInBag(ESSENCE, ESSENCE_PER_VOUCHER) then return true end
    if source == "Dark Makai" then
        -- No hunt timeout: 60 Essence takes ~10 min at Makai rates, and
        -- abandoning 4778 mid-turn-in strands the quest.
        return ensureNeed({
            map = "tercessuinotlim", cell = "m2", pad = "Left",
            monster = "Dark Makai", item = ESSENCE,
            qty = ESSENCE_PER_VOUCHER, timeout = false,
        })
    end
    print("Gem of Nulgath: farming " .. ESSENCE_PER_VOUCHER .. " "
        .. ESSENCE)
    local ok, err = Supplies.ensureMaterial(ESSENCE, ESSENCE_PER_VOUCHER,
        boss)
    if not ok then return false, err end
    return ensureInBag(ESSENCE, ESSENCE_PER_VOUCHER)
end

local function farmVoucher(target, essenceSource, boss)
    local voucherOk, voucherErr = ensureVoucher(boss)
    if not voucherOk then return false, voucherErr end
    bot.drop.add(GEM)
    while bot.inventory.count(GEM) < target do
        local q, err = acceptQuest(VOUCHER_QUEST)
        if not q then return false, err end
        local essenceOk, essenceErr = ensureEssence(essenceSource, boss)
        if not essenceOk then return false, essenceErr end
        local turned, turnErr = turnInFor(q, GEM, GEM, GEM_PER_VOUCHER,
            GEM_MAX)
        if not turned then return false, turnErr end
        print("Gem of Nulgath: Voucher Item "
            .. bot.inventory.count(GEM) .. "/" .. target)
        bot.wait(250)
    end
    return true
end

local function ownsVoidKnightSword()
    return bot.inventory.owns(VK_SWORD_MEMBER)
        or bot.inventory.owns(VK_SWORD)
end

local function farmVoidKnight(quantity)
    if not ownsVoidKnightSword() then
        return false, "Void Knight Sword not owned (items 38275 or 38254)"
    end
    local questId = bot.inventory.owns(VK_SWORD_MEMBER)
            and VK_QUEST_MEMBER or VK_QUEST
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. questId .. " did not load: " .. tostring(why)
    end

    local counts = bagCounts()
    local have = countOf(counts, GEM)
    if have >= quantity then return true end

    bot.drop.add(GEM)
    while true do
        counts = bagCounts()
        have = countOf(counts, GEM)
        if have >= quantity then break end

        local accepted, acceptErr = q.accept()
        if not accepted then
            return false, "quest " .. questId .. " did not accept: "
                .. tostring(acceptErr)
        end
        for _, step in ipairs(VK_STEPS) do
            local ok, stepErr = ensureNeed(step)
            if not ok then return false, stepErr end
        end

        counts = bagCounts()
        local before = countOf(counts, GEM)
        local beforeTotal = vkRewardTotal(counts)
        local turned, turnErr = Shared.turnIn(q, { wait_rewards = false })
        if not turned then
            return false, "quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr)
        end

        local spent = 0
        while spent < 5000 do
            counts = bagCounts()
            if countOf(counts, GEM) > before
                or vkRewardTotal(counts) > beforeTotal then
                break
            end
            spent = spent + bot.wait(100)
        end
        bot.wait(100)

        counts = bagCounts()
        have = countOf(counts, GEM)
        print("Gem of Nulgath: Void Knight Sword Quest "
            .. math.min(have, quantity) .. "/" .. quantity)
    end
    return true
end

-- Contract Exchange needs the pet in the bag. A copy in house storage
-- counts as owned but cannot be drawn into the bag, so Auto only
-- picks Contract Exchange when the pet is in the bag, bank or equipped.
local function drudgenUsable()
    bot.inventory.ensureBank()
    return bot.inventory.count(DRUDGEN) > 0
        or bot.inventory.count(DRUDGEN, "bank") > 0
        or bot.inventory.count(DRUDGEN, "equipped") > 0
end

local function autoMethod()
    if drudgenUsable() then return "Contract Exchange" end
    return "Supplies"
end

-- Farms Gems up to quantity in the bag (clamped to the 1000 stack).
-- opts.method: Auto, Contract Exchange, Voucher Item, Void Knight
-- Sword Quest, or Supplies. opts.boss: a Relic of Chaos boss name,
-- used when spinning Supplies and when farming Unidentified 13s for
-- Contract Exchange. opts.essenceSource: Dark Makai or Supplies,
-- used by Voucher Item.
function M.farm(quantity, opts)
    opts = opts or {}
    quantity = math.floor(tonumber(quantity) or GEM_MAX)
    if quantity < 1 then quantity = 1 end
    if quantity > GEM_MAX then quantity = GEM_MAX end

    local method = opts.method or "Auto"
    if method == "Auto" then method = autoMethod() end
    local boss = opts.boss or "Escherion"
    local essenceSource = opts.essenceSource or "Dark Makai"

    if bot.inventory.count(GEM) >= quantity then return true end
    if method == "Voucher Item" and essenceSource ~= "Dark Makai"
        and essenceSource ~= "Supplies" then
        return false, "unknown Essence source: " .. tostring(essenceSource)
    end

    if method == "Contract Exchange" then
        return farmContract(quantity, boss)
    elseif method == "Voucher Item" then
        return farmVoucher(quantity, essenceSource, boss)
    elseif method == "Void Knight Sword Quest" then
        return farmVoidKnight(quantity)
    elseif method == "Supplies" then
        return Supplies.ensureMaterial(GEM, quantity, boss)
    end
    return false, "unknown Method: " .. tostring(method)
end

function M.main()
    local quantity = math.floor(tonumber(input("Quantity", "1000")) or 1000)
    if quantity < 1 then quantity = 1 end
    if quantity > GEM_MAX then quantity = GEM_MAX end

    local method = input("Method", "Auto")
    if method == "Auto" then
        method = autoMethod()
        print("Gem of Nulgath: using " .. method)
    end

    local have = bot.inventory.count(GEM)
    if have >= quantity then
        print("Gem of Nulgath: already have " .. have .. "/" .. quantity)
        return true
    end
    print("Gem of Nulgath: " .. method .. ", " .. have .. "/" .. quantity)

    local ok, err = M.farm(quantity, {
        method = method,
        essenceSource = input("Essence source", "Dark Makai"),
        boss = input("Relic of Chaos boss", "Escherion"),
    })
    if not ok then
        print("Gem of Nulgath: " .. tostring(err))
        return false
    end
    print("Gem of Nulgath: done "
        .. bot.inventory.count(GEM) .. "/" .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
