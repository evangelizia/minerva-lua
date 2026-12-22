--- name: Elders' Blood (Daily)
--- keywords: elders blood, elder's blood, elders' blood, daily, experiment 107, arcangrove, gorillaphant, slain gorillaphant, nation, nulgath, roentgenium, void highlord

-- Elders' Blood (Daily): quest 802 (Experiment 107) pays 1 Elders' Blood
-- for 50 Slain Gorillaphant in Arcangrove, once a day; the 20 stack is
-- what lets scripts stockpile it across days. Ported from
-- CoreDailies.EldersBlood in refs/skua-scripts.
--
-- M.ensure(quantity) is exported so consumers that spend Elders' Blood
-- (the Roentgenium farm's quest 5660, Void Crystal B) can call it
-- instead of checking the daily themselves: it answers true when at
-- least quantity (default 1) is in the bag, running today's daily first
-- when the bag and bank together fall short. When the daily is already
-- done, it answers false with a third value of true, so callers can
-- stop for today instead of failing.
--
-- Run standalone, main() is the daily itself, not ensure(): it farms
-- today's daily whenever the bag (after withdrawing the bank) is under
-- the 20 stack, even when 1+ are already held, so running it each day
-- stockpiles Elders' Blood the way Skua's EldersBlood does (which only
-- skips at a full 20). It stops capped when today's daily is already
-- done, leaving the stockpile to grow tomorrow.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local ELDERS_BLOOD = "Elders' Blood"
local QUEST = 802
local MAX_STACK = 20

local dailyRun = false

local function ensureEldersBlood(quantity)
    quantity = math.floor(tonumber(quantity) or 1)
    if quantity < 1 then quantity = 1 end
    if Shared.ensureBag(ELDERS_BLOOD, quantity) then return true end
    if dailyRun then
        return false, "no " .. ELDERS_BLOOD .. " left; daily "
            .. QUEST .. " already ran (" .. bot.inventory.count(ELDERS_BLOOD)
            .. "/" .. quantity .. ")", true
    end
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: "
            .. tostring(why)
    end
    if (q.isDailyComplete and q.isDailyComplete()) or q.isCompleted() then
        dailyRun = true
        return false, "no " .. ELDERS_BLOOD
            .. "; daily " .. QUEST .. " is already done today", true
    end
    local accepted, err = q.accept()
    if not accepted then
        local text = tostring(err):lower()
        if q.status() == "completed"
            or text:find("already completed", 1, true)
            or text:find("today", 1, true)
            or text:find("tomorrow", 1, true)
            or text:find("once a day", 1, true)
            or text:find("daily", 1, true) then
            dailyRun = true
            return false, "no " .. ELDERS_BLOOD
                .. "; daily " .. QUEST .. " is not available now", true
        end
        return false, "daily " .. QUEST .. " did not accept: "
            .. tostring(err)
    end
    print("Elders' Blood: running daily " .. QUEST)
    bot.drop.add({ ELDERS_BLOOD, "Slain Gorillaphant" })
    local ok, huntErr = Shared.huntInCell("arcangrove", "LeftBack", "Left",
        "Gorillaphant", "Slain Gorillaphant", 50)
    if not ok then
        return false, "daily " .. QUEST .. " hunt failed: "
            .. tostring(huntErr)
    end
    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        if tostring(turnErr):lower():find("missing badge", 1, true) then
            dailyRun = true
            return false, "no " .. ELDERS_BLOOD
                .. "; daily " .. QUEST .. " is already done today", true
        end
        return false, "daily " .. QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    dailyRun = true
    if bot.inventory.count(ELDERS_BLOOD) < quantity then
        return false, ELDERS_BLOOD .. " did not reach " .. quantity
            .. " after daily " .. QUEST
            .. " (" .. bot.inventory.count(ELDERS_BLOOD) .. "/" .. quantity
            .. ")", true
    end
    return true
end

M.ensure = ensureEldersBlood
M.farm = ensureEldersBlood

function M.main()
    if Shared.ensureBag(ELDERS_BLOOD, MAX_STACK) then
        print("Elders' Blood: ready (" .. bot.inventory.count(ELDERS_BLOOD)
            .. " in the bag, stack maxed)")
        return true
    end
    local target = bot.inventory.count(ELDERS_BLOOD) + 1
    local ok, err, capped = M.ensure(target)
    if not ok then
        print("Elders' Blood: " .. tostring(err))
        return capped == true
    end
    print("Elders' Blood: ready (" .. bot.inventory.count(ELDERS_BLOOD)
        .. " in the bag)")
    return true
end

if IS_MAIN then
    M.main()
end

return M
