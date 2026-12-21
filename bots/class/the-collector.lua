--- name: The Collector Class
--- keywords: the collector, collector class, class, token of collection, terrarium, collection, daily
--- select[Rank up to 10]: Yes, No

-- The Collector class acquire, ported from Dailies/TheCollector.cs
-- and CoreDailies.CollectorClass in refs/skua-scripts: run the
-- Token of Collection dailies in the Terrarium, then buy the merge
-- class (item 30250) from shop 324 in collection for 90 tokens,
-- and rank it to 10. Cross-checked against the wiki
-- (tools/aqw-wiki: Collector Token Merge, Token of Collection)
-- and Skua's QuestData.json: the merge row is 90 Tokens of
-- Collection, and each daily pays 1 token.
--
-- The dailies are once a day (field id1, no chain slot and no
-- accept requirements, so no story gate): Tokens of Collection
-- (1316, free, 2 This Might Be A Token off a Carnivorous Cricket)
-- and, for members, Bugged by Rares! (1331) and Rarely Defeated!
-- (1332), each 2 token pieces off a Killer Cricket, all in
-- terrarium r2. A member day pays 3 tokens, a free day 1, so 90
-- tokens take weeks of daily runs: this script runs today's
-- available dailies once, counts tokens across bag, bank and
-- house, buys only when the total reaches 90, and otherwise
-- stops for today. The member turn-ins also pay Super-Fan Swag
-- Tokens C and D, which the shared turn-in registers and waits
-- for like any other reward. Any class copy counts as owned: the
-- merge item 30250, the AC item 30229 and the legacy merge item
-- 30253, as Skua checks them side by side.
--
-- Reused instead of reimplemented: the class rank-up farm
-- (bots/farm/rank-up-class) and the merge buy (lib/shared).
-- Skua's EquipClass(Farm) swap for the token hunts is not
-- ported, as in the other class ports: fights use the equipped
-- class. Leftover tokens stay in the bag, as in Skua.
--
-- M.getCollector(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")

local CLASS = "The Collector"
local MERGE_ITEM = 30250
local AC_ITEM = 30229
local LEGACY_MERGE_ITEM = 30253
local SHOP = 324
local SHOP_MAP = "collection"
local TOKEN = "Token of Collection"
local TOKEN_QTY = 90
local TOKEN_MAP = "terrarium"

local FREE_DAILY = { id = 1316, monster = "Carnivorous Cricket",
    item = "This Might Be A Token" }
local MEMBER_DAILIES = {
    { id = 1331, monster = "Killer Cricket",
        item = "This Is Definitely A Token" },
    { id = 1332, monster = "Killer Cricket",
        item = "This Could Be A Token" },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(MERGE_ITEM) or bot.inventory.owns(AC_ITEM)
        or bot.inventory.owns(LEGACY_MERGE_ITEM)
end

local function totalTokens()
    bot.inventory.ensureBank()
    return bot.inventory.count(TOKEN)
        + bot.inventory.count(TOKEN, "bank")
        + bot.inventory.count(TOKEN, "house")
end

local function dailyDone(q, err)
    if q.status() == "completed" then return true end
    local text = tostring(err):lower()
    return text:find("already completed", 1, true) ~= nil
        or text:find("today", 1, true) ~= nil
        or text:find("tomorrow", 1, true) ~= nil
        or text:find("once a day", 1, true) ~= nil
        or text:find("daily", 1, true) ~= nil
end

-- Runs one token daily: answers "ran" when it turned in, "done"
-- when today's run is already spent, or nil and why on failure.
-- The pieces needed are the quest's own turn-in requirement, so
-- a run interrupted mid-hunt resumes with whatever already
-- landed in the bag.
local function runDaily(daily)
    local q = bot.quest(daily.id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. daily.id .. " did not load: " .. tostring(why)
    end
    if q.status() == "completed" then return "done" end
    local accepted, err = q.accept()
    if not accepted then
        if dailyDone(q, err) then return "done" end
        return nil, "daily " .. daily.id .. " did not accept: " .. tostring(err)
    end
    local data = q.data()
    local need = data and data.turnin and data.turnin[1]
    local qty = need and need.qty or 2
    print("The Collector: running daily " .. daily.id)
    bot.drop.add(TOKEN)
    local ok, huntErr = Shared.huntInCell(TOKEN_MAP, "r2", "Right",
        daily.monster, daily.item, qty, { quest = q, timeout = false })
    if not ok then
        if q.status() == "completed" then return "done" end
        return nil, "daily " .. daily.id .. " hunt failed: " .. tostring(huntErr)
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return nil, "daily " .. daily.id .. " turn-in failed: " .. tostring(turnErr)
    end
    return "ran"
end

local function farmToday()
    local dailies = { FREE_DAILY }
    if engine.player.upgraded then
        for _, daily in ipairs(MEMBER_DAILIES) do
            dailies[#dailies + 1] = daily
        end
    end
    for _, daily in ipairs(dailies) do
        local result, err = runDaily(daily)
        if not result then return false, err end
        if result == "ran" then
            print("The Collector: daily " .. daily.id .. " done ("
                .. totalTokens() .. "/" .. TOKEN_QTY .. " tokens)")
        end
    end
    return true
end

function M.getCollector(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("The Collector: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "The Collector" }) then
            return false, "The Collector owned but rank 10 not reached"
        end
        return true
    end

    if totalTokens() < TOKEN_QTY then
        local ok, err = farmToday()
        if not ok then return false, err end
    end

    local tokens = totalTokens()
    if tokens < TOKEN_QTY then
        return false, "only " .. tokens .. "/" .. TOKEN_QTY
            .. " Tokens of Collection; dailies done for today, run again tomorrow"
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, MERGE_ITEM, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("The Collector: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "The Collector" }) then
        return false, "The Collector acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getCollector
M.getTheCollector = M.getCollector

function M.main()
    local ok, err = M.getCollector({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("The Collector: " .. tostring(err))
        print("The Collector: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
