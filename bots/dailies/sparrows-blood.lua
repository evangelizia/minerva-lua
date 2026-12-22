--- name: Sparrow's Blood (Daily)
--- keywords: sparrow's blood, sparrows blood, sparrow blood, daily, experiment 231, arcangrove, blood lily, snapdrake, doom dirt, crag and bamboozle, brightoak
-- Sparrow's Blood (Daily): quest 803 (Experiment 231) pays 1
-- Sparrow's Blood (stack of 3) for 30 Blood Lily, 17 Snapdrake and
-- 12 DOOM Dirt in Arcangrove, once a day. Ported from
-- CoreDailies.SparrowsBlood in refs/skua-scripts; this is the one
-- implementation Assisting Crag and Bamboozle and Brightoak used to
-- carry separately.
--
-- M.ensure() is exported so consumers that spend Sparrow's Blood can
-- call it instead of running the daily themselves: it answers true
-- when at least 1 is in the bag, running today's daily first when the
-- bag and bank are both empty. When the daily is already done, it
-- answers false with a third value of true, so callers can stop for
-- today instead of failing.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local SPARROW = "Sparrow's Blood"
local QUEST = 803

local DAILY_HUNTS = {
    { cell = "LeftBack", item = "Blood Lily", qty = 30 },
    { cell = "RightBack", item = "Snapdrake", qty = 17 },
    { cell = "Back", item = "DOOM Dirt", qty = 12 },
}

local dailyRun = false

local function ensureSparrowsBlood()
    if Shared.ensureBag(SPARROW, 1) then return true end
    if dailyRun then
        return false, "no Sparrow's Blood left; daily " .. QUEST
            .. " already ran", true
    end
    local q = bot.quest(QUEST)
    local known, knownErr = q.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: "
            .. tostring(knownErr)
    end
    if (q.isDailyComplete and q.isDailyComplete()) or q.isCompleted() then
        dailyRun = true
        return false, "no Sparrow's Blood; daily " .. QUEST
            .. " is already done today", true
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
            return false, "no Sparrow's Blood; daily " .. QUEST
                .. " is not available now", true
        end
        return false, "daily " .. QUEST .. " did not accept: "
            .. tostring(err)
    end
    bot.drop.add({ SPARROW, "DOOM Dirt", "Snapdrake", "Blood Lily" })
    for _, hunt in ipairs(DAILY_HUNTS) do
        local ok, huntErr = Shared.huntInCell("arcangrove", hunt.cell,
            "Left", nil, hunt.item, hunt.qty)
        if not ok then
            return false, "daily " .. QUEST .. " " .. hunt.item
                .. " hunt failed: " .. tostring(huntErr)
        end
    end
    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        if tostring(turnErr):lower():find("missing badge", 1, true) then
            dailyRun = true
            return false, "no Sparrow's Blood; daily " .. QUEST
                .. " is already done today", true
        end
        return false, "daily " .. QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    dailyRun = true
    if bot.inventory.count(SPARROW) < 1 then
        return false, "Sparrow's Blood did not arrive after daily "
            .. QUEST
    end
    return true
end

M.ensure = ensureSparrowsBlood
M.farm = ensureSparrowsBlood

function M.main()
    local ok, err, capped = M.ensure()
    if not ok then
        print("Sparrow's Blood: " .. tostring(err))
        return capped == true
    end
    print("Sparrow's Blood: ready (" .. bot.inventory.count(SPARROW)
        .. " in the bag)")
    return true
end

if IS_MAIN then
    M.main()
end

return M
