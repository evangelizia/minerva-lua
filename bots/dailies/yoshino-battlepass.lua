--- name: Yoshino Battlepass (Daily)
--- keywords: yoshino, battlepass, limited event coin, daily, seasonal
--- input[Quest ID]: number, 5720
--- input[Monster]: string, Auto

-- Yoshino's Limited Time Event daily, ported from Skua's
-- KillYoshinoBoss: accept the quest, kill the summoned proof
-- monster in /yoshino, turn in for Limited Event Coins toward
-- the battlepass levels. The quest is seasonal — off-season the
-- server does not answer for it at all, and the summoned monster
-- and proof names rotate, so the proof item is read from the
-- live quest definition and the dropper is auto-found by item
-- unless Monster pins one. One turn-in per day.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "Yoshino"
local COIN = "Limited Event Coin"
local MAP = "yoshino"
local CELL = "r2"
local PAD = "Right"

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

function M.main()
    local questId = math.floor(tonumber(input("Quest ID", "5720")) or 5720)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        print(LABEL .. ": quest " .. questId .. " unavailable (" .. tostring(why)
            .. "); Yoshino dailies are seasonal")
        return false
    end
    if (q.isDailyComplete and q.isDailyComplete()) or q.isCompleted() then
        print(LABEL .. ": daily already done today")
        return true
    end

    local data = q.data()
    local proofId = data and data.turnin and data.turnin[1] and data.turnin[1].item
    if not proofId then
        print(LABEL .. ": quest " .. questId .. " has no turn-in item")
        return false
    end
    local proof = engine.inventory.nameOf(proofId)
    if not proof then
        print(LABEL .. ": turn-in item " .. tostring(proofId) .. " unnamed")
        return false
    end

    local accepted, acceptErr = q.accept()
    if not accepted then
        local text = tostring(acceptErr):lower()
        if q.status() == "completed"
            or text:find("already completed", 1, true)
            or text:find("today", 1, true) then
            print(LABEL .. ": daily already done today")
            return true
        end
        print(LABEL .. ": quest " .. questId .. " did not accept: "
            .. tostring(acceptErr))
        return false
    end

    bot.drop.add({ COIN, proof })
    local coinsBefore = bot.inventory.count(COIN)
    local monster = input("Monster", "Auto")
    local hunted, huntErr
    if monster ~= "Auto" then
        hunted, huntErr = Shared.huntItem(MAP,
            { cell = CELL, pad = PAD, monster = monster, item = proof, qty = 1 },
            { quest = q })
    else
        hunted, huntErr = bot.hunt(proof, 1, { map = MAP, quest = q })
    end
    if not hunted then
        print(LABEL .. ": proof hunt failed: " .. tostring(huntErr))
        return false
    end

    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        print(LABEL .. ": turn-in failed: " .. tostring(turnErr))
        return false
    end
    if not Shared.waitFor(COIN, coinsBefore + 1, { timeout = 10000 }) then
        print(LABEL .. ": " .. COIN .. " did not arrive after turn-in")
        return false
    end
    print(LABEL .. ": done, " .. COIN .. " x" .. bot.inventory.count(COIN))
    return true
end

if IS_MAIN then
    M.main()
end

return M
