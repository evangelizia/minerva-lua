--- name: Cryomancer Class
--- keywords: cryomancer, class, glacera ice token, frozen tower, frozentower, frozen ruins, glacial, daily
--- select[Rank up to 10]: Yes, No

-- Cryomancer class acquire, ported from Dailies/Cryomancer.cs and
-- CoreDailies.Cryomancer in refs/skua-scripts: finish the Frozen
-- Tower story (bots/story/glacera/01-frozen-tower), farm Glacera
-- Ice Tokens from the frozentower dailies, buy the merge class
-- (item 27525) from shop 1056 in frozenruins for 84 tokens, and
-- rank it to 10. Cross-checked against the wiki (tools/aqw-wiki:
-- Cryomancer Class shop, Glacera Ice Token): the merge row is 84
-- tokens, and Syrrus only offers the shop after Defeat the
-- FrostSpawn Invaders (3937), the Frozen Tower finale. Skua
-- calls GlaceraStory.DoAll(true) here, but that bool only returns
-- from FrozenTower and then runs the whole saga anyway; this port
-- runs the Frozen Tower chapter direct, which is the gate the
-- token dailies actually share (slot 185 at value 31).
--
-- The dailies are once a day: LEGEND Glacera Ice Token (3965,
-- members, 18 tokens) and Glacera Ice Token (3966, 12 tokens),
-- each for 1 Dark Ice off a Frost Invader in frozentower, both at
-- level 50. A member day pays 30 tokens, a free day 12, so 84
-- tokens take days: this script runs today's available dailies
-- once, counts tokens across bag, bank and house, buys only when
-- the total reaches 84, and otherwise stops for today. Daily
-- completion reads the raw quest status, not isCompleted: the
-- dailies share slot 185 value 31 with 3937, so the chain check
-- reads done forever. Leftover tokens are banked, as Skua banks
-- them (they spend at 0 AC sellback but buy shop cosmetics). The
-- AC copy (item 27437) counts as owned too, as Frost SpiritReaver
-- treats the two class items side by side in Skua.
--
-- Reused instead of reimplemented: the Frozen Tower chapter, the
-- level 50 farm (bots/farm/leveling) when below the daily quest
-- level, the class rank-up farm (bots/farm/rank-up-class), and
-- the merge buy (lib/shared). Skua's EquipClass(Farm) swap for
-- the token hunt is not ported, as in the other class ports.
--
-- M.getCryomancer(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local RankUp = require("bots.farm.rank-up-class")
local FrozenTower = require("bots.story.glacera.01-frozen-tower")

local CLASS = "Cryomancer"
local MERGE_ITEM = 27525
local AC_ITEM = 27437
local SHOP = 1056
local SHOP_MAP = "frozenruins"
local TOKEN = "Glacera Ice Token"
local TOKEN_QTY = 84
local TOKEN_MAP = "frozentower"
local TOKEN_MONSTER = "Frost Invader"
local TOKEN_ITEM = "Dark Ice"
local MEMBER_QUEST = 3965
local FREE_QUEST = 3966
local BASE_LEVEL = 50

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(MERGE_ITEM) or bot.inventory.owns(AC_ITEM)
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
local function runDaily(questId)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. questId .. " did not load: " .. tostring(why)
    end
    if q.status() == "completed" then return "done" end
    local accepted, err = q.accept()
    if not accepted then
        if dailyDone(q, err) then return "done" end
        return nil, "daily " .. questId .. " did not accept: " .. tostring(err)
    end
    print("Cryomancer: running daily " .. questId)
    local ok, huntErr = Shared.huntItem(TOKEN_MAP, {
        monster = TOKEN_MONSTER, item = TOKEN_ITEM, qty = 1,
    }, { quest = q, timeout = false })
    if not ok then
        if q.status() == "completed" then return "done" end
        return nil, "daily " .. questId .. " hunt failed: " .. tostring(huntErr)
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return nil, "daily " .. questId .. " turn-in failed: " .. tostring(turnErr)
    end
    return "ran"
end

local function farmToday()
    local quests = { FREE_QUEST }
    if engine.player.upgraded then
        quests = { MEMBER_QUEST, FREE_QUEST }
    end
    for _, questId in ipairs(quests) do
        local result, err = runDaily(questId)
        if not result then return false, err end
        if result == "ran" then
            print("Cryomancer: daily " .. questId .. " done ("
                .. totalTokens() .. "/" .. TOKEN_QTY .. " tokens)")
        end
    end
    return true
end

function M.getCryomancer(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Cryomancer: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Cryomancer" }) then
            return false, "Cryomancer owned but rank 10 not reached"
        end
        return true
    end

    if not FrozenTower.main() then
        return false, "Frozen Tower story not complete"
    end

    if (bot.player.level or 0) < BASE_LEVEL then
        if not Leveling.main(BASE_LEVEL) then
            return false, "level " .. BASE_LEVEL .. " not reached"
        end
    end

    if totalTokens() < TOKEN_QTY then
        local ok, err = farmToday()
        if not ok then return false, err end
    end

    local tokens = totalTokens()
    if tokens < TOKEN_QTY then
        return false, "only " .. tokens .. "/" .. TOKEN_QTY
            .. " Glacera Ice Tokens; dailies done for today, run again tomorrow"
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, MERGE_ITEM, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Cryomancer: acquired")

    local leftover = bot.inventory.count(TOKEN)
    if leftover > 0 then
        pcall(bot.inventory.bankDeposit, TOKEN)
    end

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Cryomancer" }) then
        return false, "Cryomancer acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getCryomancer

function M.main()
    local ok, err = M.getCryomancer({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Cryomancer: " .. tostring(err))
        print("Cryomancer: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
