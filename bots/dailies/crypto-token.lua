--- name: Crypto Token (Daily)
--- keywords: crypto token, odd's 'n' ends, curio, boxes, sneevil, metal ore, infernal ice heart, frostval barbarian

-- Crypto Token daily, a port of CoreDailies.CryptoToken in
-- refs/skua-scripts: quest 6187 (Odd's 'n' Ends) in boxes pays
-- one Crypto Token per day for a Metal Ore off Sneevil in the
-- Closet. M.ensure() runs today's turn-in when it is still
-- available and answers true when one landed; capped (already
-- done today) answers false with a third value of true, the way
-- Sparrow's Blood does, so callers can stop for the day instead
-- of failing. Tokens stack in the bag; callers that need a
-- total count bag and bank themselves.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local TOKEN = "Crypto Token"
local QUEST = 6187

local dailyRun = false

local function ensureCryptoToken()
    if dailyRun then
        return false, "no Crypto Token left; daily " .. QUEST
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
        return false, "no Crypto Token; daily " .. QUEST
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
            return false, "no Crypto Token; daily " .. QUEST
                .. " is not available now", true
        end
        return false, "daily " .. QUEST .. " did not accept: "
            .. tostring(err)
    end
    bot.drop.add({ TOKEN, "Metal Ore" })
    local target = bot.inventory.count("Metal Ore") + 1
    local hunted, huntErr = Shared.huntInCell("boxes", "Closet",
        "Center", "Sneevil", "Metal Ore", target, { timeout = false })
    if not hunted then
        return false, "daily " .. QUEST .. " Metal Ore hunt failed: "
            .. tostring(huntErr)
    end
    local before = bot.inventory.count(TOKEN)
    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        if tostring(turnErr):lower():find("missing badge", 1, true) then
            dailyRun = true
            return false, "no Crypto Token; daily " .. QUEST
                .. " is already done today", true
        end
        return false, "daily " .. QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    dailyRun = true
    if not Shared.waitFor(TOKEN, before + 1, { timeout = 5000 }) then
        return false, TOKEN .. " did not arrive after turn-in"
    end
    return true
end

M.ensure = ensureCryptoToken
M.farm = ensureCryptoToken

function M.main()
    local ok, err, capped = M.ensure()
    if not ok then
        print("Crypto Token: " .. tostring(err))
        return capped == true
    end
    print("Crypto Token: ready (" .. bot.inventory.count(TOKEN)
        .. " in the bag)")
    return true
end

if IS_MAIN then
    M.main()
end

return M
