--- name: Free Boosts
--- keywords: free boosts, free boost, reagents for zifwin, zifwin, gold boost, class boost, reputation boost, 6208
--- input[Gold Boost]: number, 1
--- input[Class Boost]: number, 1
--- input[Reputation Boost]: number, 1

-- Free Boosts, ported from Other/FreeBoosts/
-- FreeBoostsQuest(10mns)[Rng].cs in refs/skua-scripts.
--
-- Quest 6208 "Reagents for Zifwin" consumes 2 Trollola Nectar,
-- 1 Nimblestem and 3 Moglinberries per turn-in and rolls one of:
-- GOLD Boost! (10 min), CLASS Boost! (10 min), REPUTATION Boost!
-- (10 min), Scroll of Satisfying Snooze or Scroll of Distracting Hugs.
-- The inputs are the target quantities of each boost to hold; set a
-- target to 0 to skip it. Banked copies are withdrawn before counting.
-- Reagents are permanent items, not temporary quest items. Fights use
-- the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "FreeBoosts"
local QUEST = 6208
local MAX_QTY = 9999
local REWARD_WAIT = 10000

local BOOSTS = {
    { key = "gold", label = "GOLD", item = "GOLD Boost! (10 min)" },
    { key = "class", label = "CLASS", item = "CLASS Boost! (10 min)" },
    { key = "reputation", label = "REPUTATION",
        item = "REPUTATION Boost! (10 min)" },
}

local REWARDS = {
    "GOLD Boost! (10 min)",
    "CLASS Boost! (10 min)",
    "REPUTATION Boost! (10 min)",
    "Scroll of Satisfying Snooze",
    "Scroll of Distracting Hugs",
}

local REAGENTS = {
    [11469] = { item = "Nimblestem", map = "cloister", monster = "Acornent" },
    [11476] = { item = "Trollola Nectar", map = "bloodtusk",
        monster = "Trollola Plant" },
    [42837] = { item = "Moglinberries", map = "nibbleon",
        monster = "Dark Makai" },
}

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function readTarget(name, fallback)
    local value = math.floor(tonumber(input(name, fallback)) or fallback)
    if value < 0 then value = 0 end
    if value > MAX_QTY then value = MAX_QTY end
    return value
end

local function reached(targets)
    for _, boost in ipairs(BOOSTS) do
        if bot.inventory.count(boost.item) < (targets[boost.key] or 0) then
            return false
        end
    end
    return true
end

local function rewardTotal()
    local total = 0
    for _, item in ipairs(REWARDS) do
        total = total + bot.inventory.count(item)
    end
    return total
end

local function progress(targets)
    local parts = {}
    for _, boost in ipairs(BOOSTS) do
        parts[#parts + 1] = boost.label .. " "
            .. bot.inventory.count(boost.item) .. "/"
            .. (targets[boost.key] or 0)
    end
    return table.concat(parts, ", ")
end

local function ensureReagents(q)
    local data = q.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        return false, "quest " .. QUEST .. " has no reagent requirements"
    end
    for _, need in ipairs(needs) do
        local src = REAGENTS[need.item]
        if not src then
            return false, "no known source for quest " .. QUEST
                .. " reagent " .. tostring(need.item)
        end
        local want = math.max(1, tonumber(need.qty) or 1)
        if bot.inventory.count(need.item) < want then
            local _, bankErr = Shared.withdrawBank(need.item)
            if bankErr then
                return false, "could not withdraw " .. src.item .. ": "
                    .. tostring(bankErr)
            end
        end
        if bot.inventory.count(need.item) < want then
            print(LABEL .. ": hunting " .. src.item .. " in " .. src.map)
            local ok, err = Shared.huntMonster(src.map, src.monster,
                src.item, want, { timeout = false, quest = q })
            if not ok then
                return false, src.item .. " hunt failed: " .. tostring(err)
            end
        end
        if bot.inventory.count(need.item) < want then
            return false, src.item .. " did not arrive"
        end
    end
    return true
end

local function waitReward(before)
    local started = engine.now()
    while engine.now() - started < REWARD_WAIT do
        bot.drop.pickup(REWARDS)
        if rewardTotal() > before then return true end
        bot.wait(250)
    end
    return rewardTotal() > before
end

function M.farm(opts)
    opts = opts or {}
    local targets = {
        gold = math.max(0, math.min(MAX_QTY,
            math.floor(opts.gold or 1))),
        ["class"] = math.max(0, math.min(MAX_QTY,
            math.floor(opts["class"] or 1))),
        reputation = math.max(0, math.min(MAX_QTY,
            math.floor(opts.reputation or 1))),
    }
    local anyTarget = false
    for _, boost in ipairs(BOOSTS) do
        if (targets[boost.key] or 0) > 0 then anyTarget = true end
    end
    if not anyTarget then
        return false, "set at least one boost target above 0"
    end

    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: " .. tostring(why)
    end

    bot.inventory.ensureBank()
    for _, boost in ipairs(BOOSTS) do
        if (targets[boost.key] or 0) > 0 then
            local _, bankErr = Shared.withdrawBank(boost.item)
            if bankErr then
                return false, "could not withdraw " .. boost.item .. ": "
                    .. tostring(bankErr)
            end
        end
    end
    for _, item in ipairs(REWARDS) do bot.drop.add(item) end

    if reached(targets) then
        print(LABEL .. ": already holding " .. progress(targets))
        return true
    end

    local turnins = 0
    while not reached(targets) do
        local accepted, acceptErr = Shared.acceptQuest(QUEST)
        if not accepted then
            return false, "quest " .. QUEST .. " did not accept: "
                .. tostring(acceptErr)
        end
        q = accepted
        local ok, err = ensureReagents(q)
        if not ok then return false, err end
        local before = rewardTotal()
        local turned, turnErr = Shared.turnIn(q, {
            register_rewards = true,
            wait_rewards = false,
        })
        if not turned then
            return false, "quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        turnins = turnins + 1
        if not waitReward(before) then
            return false, "no reward arrived after turn-in " .. turnins
        end
        print(LABEL .. ": turn-in " .. turnins .. " ("
            .. progress(targets) .. ")")
    end
    print(LABEL .. ": complete after " .. turnins .. " turn-ins ("
        .. progress(targets) .. ")")
    return true
end

function M.main()
    local ok, err = M.farm({
        gold = readTarget("Gold Boost", 1),
        ["class"] = readTarget("Class Boost", 1),
        reputation = readTarget("Reputation Boost", 1),
    })
    if not ok then print(LABEL .. ": " .. tostring(err)) end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
