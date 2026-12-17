--- name: New Worlds, New Opportunities
--- keywords: new worlds new opportunities, nwno, nation, nulgath, bounty hunter's drone pet, nulgath's birthday gift, pet, unidentified 13, uni 13, uni13, totem of nulgath, blood gem, fiend token
--- select[Reward]: All, Unidentified 13, Tainted Gem, Voucher of Nulgath, Voucher of Nulgath (non-mem), Totem of Nulgath, Gem of Nulgath, Fiend Token, Blood Gem of the Archfiend, Archfiend's Birthday Cake, Fiendish Caladbolg, Dark Crystal Shard, Diamond of Nulgath
--- input[Quantity]: number, 1

-- New Worlds, New Opportunities (6183 with Bounty Hunter's Drone Pet, 6697
-- with Nulgath's Birthday Gift): each turn-in hunts Slugfit Horn x5,
-- Cyclops Horn x3, Makai Fang x5, Imp Flame x3 and Wereboar Tusk x2, and
-- grants one random reward from the twelve. Ported from
-- CoreNation.NewWorldsNewOpportunities.
--
-- M.farm(item, quantity) turns the quest in until the bag holds quantity
-- of that reward; M.farmAll() maxes every reward. Every method is exported
-- so other scripts can require this file without running main. Quantity
-- applies to a named reward; All maxes every reward.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local PETS = {
    { item = "Bounty Hunter's Drone Pet", quest = 6183 },
    { item = "Nulgath's Birthday Gift", quest = 6697 },
}

local REWARDS = {
    { name = "Unidentified 13", max = 13 },
    { name = "Tainted Gem", max = 1000 },
    { name = "Voucher of Nulgath", max = 1 },
    { name = "Voucher of Nulgath (non-mem)", max = 1 },
    { name = "Totem of Nulgath", max = 100 },
    { name = "Gem of Nulgath", max = 1000 },
    { name = "Fiend Token", max = 30 },
    { name = "Blood Gem of the Archfiend", max = 100 },
    { name = "Archfiend's Birthday Cake", max = 1 },
    { name = "Fiendish Caladbolg", max = 1 },
    { name = "Dark Crystal Shard", max = 1000 },
    { name = "Diamond of Nulgath", max = 1000 },
}

local STEPS = {
    { map = "mobius", monster = "Slugfit", item = "Slugfit Horn", qty = 5 },
    { map = "faerie", monster = "Cyclops Warlord", item = "Cyclops Horn", qty = 3 },
    { map = "tercessuinotlim", cell = "m2", pad = "Top",
        monster = "Dark Makai", item = "Makai Fang", qty = 5 },
    { map = "hydra", monster = "Fire Imp", item = "Imp Flame", qty = 3 },
    { map = "greenguardwest", monster = "Big Bad Boar",
        item = "Wereboar Tusk", qty = 2 },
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
    for _, reward in ipairs(REWARDS) do add(reward.name) end
    for _, step in ipairs(STEPS) do add(step.item) end
end

local WANTED = {}
for _, name in ipairs(TRACKED) do WANTED[nameKey(name)] = true end

-- One pass over the bag counts every reward and quest item at once; calling
-- bot.inventory.count once per name rescans the whole bag each time.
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

local function rewardTotal(counts)
    local total = 0
    for _, reward in ipairs(REWARDS) do
        total = total + countOf(counts, reward.name)
    end
    return total
end

local function rewardByName(name)
    local wanted = nameKey(name)
    for _, reward in ipairs(REWARDS) do
        if nameKey(reward.name) == wanted then return reward end
    end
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

local function ensurePet()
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

local function ensureQuest(questId)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. questId .. " did not load: " .. tostring(why)
    end
    local accepted, err = q.accept()
    if not accepted then
        return nil, "quest " .. questId .. " did not accept: " .. tostring(err)
    end
    return q
end

-- The pet owned and its quest id, or nil and a reason when neither pet is
-- owned. Exported so callers can check whether the pet method is available.
function M.petQuest()
    return ensurePet()
end

-- Farms the selected reward until the bag holds quantity of it. Each
-- turn-in gives one random reward, so the loop repeats until the count
-- reaches quantity.
function M.farm(item, quantity)
    quantity = math.floor(tonumber(quantity) or 1)
    if quantity < 1 then quantity = 1 end
    local reward = rewardByName(item)
    if not reward then
        return false, "not a New Worlds, New Opportunities reward: "
            .. tostring(item)
    end

    if quantity > reward.max then quantity = reward.max end

    Shared.ensureBag(reward.name, quantity)
    local counts = bagCounts()
    local have = countOf(counts, reward.name)
    if have >= quantity then return true end

    local pet, questId, petErr = ensurePet()
    if not pet then return false, petErr end

    print("New Worlds, New Opportunities: " .. reward.name .. " "
        .. have .. "/" .. quantity .. " with " .. pet
        .. " (quest " .. questId .. ")")
    bot.drop.add(reward.name)

    while true do
        counts = bagCounts()
        have = countOf(counts, reward.name)
        if have >= quantity then break end

        local q, err = ensureQuest(questId)
        if not q then return false, err end
        for _, step in ipairs(STEPS) do
            local ok, stepErr = ensureNeed(step)
            if not ok then return false, stepErr end
        end

        counts = bagCounts()
        local before = countOf(counts, reward.name)
        local beforeTotal = rewardTotal(counts)
        local turned, turnErr = Shared.turnIn(q, { wait_rewards = false })
        if not turned then
            return false, "quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr)
        end

        local spent = 0
        while spent < 5000 do
            counts = bagCounts()
            if countOf(counts, reward.name) > before
                or rewardTotal(counts) > beforeTotal then
                break
            end
            spent = spent + bot.wait(100)
        end
        bot.wait(100)

        counts = bagCounts()
        have = countOf(counts, reward.name)
        print("New Worlds, New Opportunities: " .. reward.name .. " "
            .. math.min(have, quantity) .. "/" .. quantity)
    end
    return true
end

-- Farms every reward up to its stack cap, one reward at a time.
function M.farmAll()
    local counts = bagCounts()
    local pending = false
    for _, reward in ipairs(REWARDS) do
        if countOf(counts, reward.name) < reward.max then
            pending = true
            break
        end
    end
    if not pending then
        print("New Worlds, New Opportunities: all rewards already maxed")
        return true
    end

    local pet, _, petErr = ensurePet()
    if not pet then return false, petErr end

    for _, reward in ipairs(REWARDS) do
        local ok, err = M.farm(reward.name, reward.max)
        if not ok then return false, err end
    end
    print("New Worlds, New Opportunities: all rewards maxed")
    return true
end

function M.main()
    local choice = input("Reward", "All")
    if choice == "All" then
        local ok, err = M.farmAll()
        if not ok then
            print("New Worlds, New Opportunities: " .. tostring(err))
            return false
        end
        return true
    end

    local reward = rewardByName(choice)
    if not reward then
        print("New Worlds, New Opportunities: unknown Reward: "
            .. tostring(choice))
        return false
    end
    local quantity = math.floor(tonumber(input("Quantity", "1")) or 1)
    if quantity < 1 then quantity = 1 end
    if quantity > reward.max then quantity = reward.max end

    if bot.inventory.count(reward.name) >= quantity then
        print("New Worlds, New Opportunities: already have "
            .. bot.inventory.count(reward.name) .. "/" .. quantity .. " "
            .. reward.name)
        return true
    end

    local ok, err = M.farm(reward.name, quantity)
    if not ok then
        print("New Worlds, New Opportunities: " .. tostring(err))
        return false
    end
    print("New Worlds, New Opportunities: done "
        .. bot.inventory.count(reward.name) .. "/" .. quantity .. " "
        .. reward.name)
    return true
end

if IS_MAIN then
    M.main()
end

return M
