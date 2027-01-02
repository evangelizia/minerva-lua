--- name: Chrono Assassin Class
--- keywords: chrono assassin, class, tachyon, saeculum gem, deep portalspace, chronos class quest
--- select[Rank up to 10]: Yes, No

-- Chrono Assassin class unlock, ported from
-- Other/Classes/Members-CLasses/ChronoAssassin[Mem].cs (GetChronoAss)
-- in refs/skua-scripts: farm 12 Saeculum Gems through the repeatable
-- Chronos Class Quest (5085), buy the class from the Tachyon Merge
-- (shop 1251, tachyon) and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki): the merge row
-- costs Saeculum Gem x12; the quest pays one gem per turn-in and
-- takes Svelgr Fang x1 (Svelgr the Devourer, tachyon), Sands of
-- Time x6 (Chronorysa, portalwar) and Wraith Wisp x12 (Time Wraith,
-- portalmaze). Member only, like the Deep Portalspace itself.
--
-- Reused instead of reimplemented: the accept-harvest-turn-in cycle
-- and the hunts (lib/shared) and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getChronoAssassin(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")

local LABEL = "Chrono Assassin"
local CLASS = "Chrono Assassin"
local QUEST = 5085
local SHOP = 1251
local SHOP_MAP = "tachyon"
local GEM_QTY = 12

-- Quest item ids: "Wraith Wisp" is also a Portal War daily reward,
-- so the hunt counts the id, not the name.
local SVELGR_FANG = 35092
local SANDS_OF_TIME = 35093
local WRAITH_WISP = 35094

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS)
end

local function ensureIngredient(item, qty, hunt)
    if bot.inventory.count(item) >= qty then return true end
    Shared.ensureBag(item, qty)
    if bot.inventory.count(item) >= qty then return true end
    return hunt()
end

-- One turn-in's worth of the quest items: hunt each drop source for
-- its share, then the cycle turns the quest in and banks the gem.
local function harvestGems()
    local q = bot.quest(QUEST)
    local function hunt(map, monster, item, qty)
        return Shared.huntMonster(map, monster, item, qty,
            { quest = q, timeout = false })
    end
    local ok, err = ensureIngredient(SVELGR_FANG, 1, function()
        return hunt("tachyon", "Svelgr the Devourer", SVELGR_FANG, 1)
    end)
    if not ok then return false, err end
    ok, err = ensureIngredient(SANDS_OF_TIME, 6, function()
        return hunt("portalwar", "Chronorysa", SANDS_OF_TIME, 6)
    end)
    if not ok then return false, err end
    ok, err = ensureIngredient(WRAITH_WISP, 12, function()
        return hunt("portalmaze", "Time Wraith", WRAITH_WISP, 12)
    end)
    if not ok then return false, err end
    return true
end

function M.getChronoAssassin(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print(LABEL .. ": already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
            return false, LABEL .. " owned but rank 10 not reached"
        end
        return true
    end

    if not engine.player.upgraded then
        return false, LABEL .. " is a member class (Tachyon Merge)"
    end

    print(LABEL .. ": farming " .. GEM_QTY .. " Saeculum Gems")
    local farmed, farmErr = Shared.cycleQuest(QUEST, "Saeculum Gem",
        GEM_QTY, nil, harvestGems)
    if not farmed then
        return false, "Saeculum Gems: " .. tostring(farmErr)
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print(LABEL .. ": acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
        return false, LABEL .. " acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getChronoAssassin

function M.main()
    local ok, err = M.getChronoAssassin({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        if not owned() then
            print(LABEL .. ": not acquired")
        end
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M