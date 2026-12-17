--- name: Unidentified 13
--- keywords: unidentified 13, uni 13, uni13, nation, nulgath, void knight sword quest, new worlds new opportunities, supplies, relic of chaos
--- select[Method]: Auto, New Worlds New Opportunities, Void Knight Sword Quest, Supplies
--- input[Quantity]: number, 13
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- Unidentified 13 is a 13-stack Nation material. Auto uses a pet's New
-- Worlds, New Opportunities quest (6183/6697) when a pet is owned, else the
-- Void Knight Sword Quest (5662 or 5659) when its sword (38275/38254) is
-- owned, else Supplies (2857). Ported from CoreNation.FarmUni13.
--
-- M.farmUni13(quantity, opts) farms up to quantity in the bag; opts takes
-- method and boss with the same values as the selects below.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local NWNO = require("bots.farm.nation.new-worlds-new-opportunities")
local Supplies = require("bots.farm.nation.supplies")

local UNI13 = "Unidentified 13"
local UNI13_MAX = 13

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

local WANTED = {}
for _, name in ipairs(TRACKED) do WANTED[nameKey(name)] = true end

-- One pass over the bag counts the rewards and quest items at once.
local function bagCounts()
    local counts = {}
    for _, row in pairs(engine.inventory.items or {}) do
        if type(row) == "table" and row.name then
            local key = nameKey(row.name)
            if WANTED[key] then
                counts[key] = (counts[key] or 0) + (row.qty or 0)
            end
        end
    end
    return counts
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
            step.monster, step.item, step.qty)
    else
        ok, err = Shared.huntMonster(step.map, step.monster, step.item,
            step.qty)
    end
    if not ok then
        return false, step.item .. " hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(step.item) < step.qty then
        return false, step.item .. " did not reach " .. step.qty
    end
    return true
end

local function hasNWNOPet()
    return bot.inventory.owns("Bounty Hunter's Drone Pet")
        or bot.inventory.owns("Nulgath's Birthday Gift")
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
    local have = countOf(counts, UNI13)
    if have >= quantity then return true end

    while true do
        counts = bagCounts()
        have = countOf(counts, UNI13)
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
        local before = countOf(counts, UNI13)
        local beforeTotal = vkRewardTotal(counts)
        local turned, turnErr = Shared.turnIn(q, { wait_rewards = false })
        if not turned then
            return false, "quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr)
        end

        local spent = 0
        while spent < 5000 do
            counts = bagCounts()
            if countOf(counts, UNI13) > before
                or vkRewardTotal(counts) > beforeTotal then
                break
            end
            spent = spent + bot.wait(100)
        end
        bot.wait(100)

        counts = bagCounts()
        have = countOf(counts, UNI13)
        print("Unidentified 13: Void Knight Sword Quest "
            .. math.min(have, quantity) .. "/" .. quantity)
    end
    return true
end

function M.farmUni13(quantity, opts)
    opts = opts or {}
    quantity = math.floor(tonumber(quantity) or UNI13_MAX)
    if quantity < 1 then quantity = 1 end
    if quantity > UNI13_MAX then quantity = UNI13_MAX end

    Shared.ensureBag(UNI13, quantity)
    local have = bot.inventory.count(UNI13)
    if have >= quantity then return true end

    local method = opts.method or "Auto"
    if method == "Auto" then
        if hasNWNOPet() then
            method = "New Worlds New Opportunities"
        elseif ownsVoidKnightSword() then
            method = "Void Knight Sword Quest"
        else
            method = "Supplies"
        end
    end
    print("Unidentified 13: " .. method .. ", " .. have .. "/" .. quantity)

    if method == "New Worlds New Opportunities" then
        return NWNO.farm(UNI13, quantity)
    elseif method == "Void Knight Sword Quest" then
        return farmVoidKnight(quantity)
    elseif method == "Supplies" then
        return Supplies.spinFor(UNI13, quantity, opts.boss or "Escherion")
    end
    return false, "unknown Method: " .. tostring(method)
end

M.farm = M.farmUni13

function M.main()
    local quantity = math.floor(tonumber(input("Quantity", "13")) or 13)
    if quantity < 1 then quantity = 1 end
    if quantity > UNI13_MAX then quantity = UNI13_MAX end
    local method = input("Method", "Auto")
    local boss = input("Relic of Chaos boss", "Escherion")

    local have = bot.inventory.count(UNI13)
    if have >= quantity then
        print("Unidentified 13: already have " .. have .. "/" .. quantity)
        return true
    end

    local ok, err = M.farmUni13(quantity, { method = method, boss = boss })
    if not ok then
        print("Unidentified 13: " .. tostring(err))
        return false
    end
    print("Unidentified 13: done "
        .. bot.inventory.count(UNI13) .. "/" .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
