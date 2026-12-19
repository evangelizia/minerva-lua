--- name: First Observatory
--- keywords: story, elegy of madness, darkon, first observatory, observatory

-- First Observatory, ported from CoreAstravia.FirstObservatory.
-- Quests 8630-8641 in the First Observatory.
--
-- 8640 and 8641 share chain value 11 on slot 454, so the slot
-- alone reads 8641 as completed the moment 8640 turns in.
-- 8641 is therefore guarded and run by server status, not by
-- isCompleted, and hunted by hand instead of completeQuest.
-- The status guard alone re-runs 8641 on every restart (it is
-- repeatable, so its status never stays completed), so Genesis
-- Garden (the next chapter on slot 454) being complete also
-- counts as this chapter done.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function statusCompleted(id)
    local q = bot.quest(id)
    q.ensureKnown()
    return q.status() == "completed"
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("FirstObservatory: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("FirstObservatory: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("FirstObservatory: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("FirstObservatory: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

-- Send the room's map items until the accepted quest has every turn-in item;
-- map rooms hand out several quest items or changed counts. Hunts run first.
local function collectForQuest(q, map, sends)
    local arrived, joinErr = bot.travel(map)
    if arrived == false then
        return false, "could not join " .. tostring(map) .. ": " .. tostring(joinErr)
    end
    if bot.player.map == nil
        or tostring(bot.player.map):lower() ~= tostring(map):lower() then
        return false, "could not join " .. tostring(map)
    end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= MAP_ITEM_TIMEOUT then
            return false, "map items did not arrive in " .. tostring(map)
        end
        local problem = q.turnInProblem()
        for _, send in ipairs(sends) do
            if q.isReady() then return true end
            engine.send("getMapItem", send)
            bot.wait(MAP_ITEM_PACE)
            if q.isReady() or q.turnInProblem() ~= problem then break end
        end
    end
    return true
end

local function mapItemQuest(id, map, sends, hunts)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, need in ipairs(hunts or {}) do
        local ok, err = Shared.huntItem(map, need)
        if not ok then
            error("FirstObservatory: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("FirstObservatory: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if statusCompleted(8641) or completedBefore(8687) then
        print("FirstObservatory: already complete")
        return
    end

    mapItemQuest(8630, "firstobservatory", { 10083 })
    killQuest(8631, "firstobservatory", {
        { monster = "Astra Scorpio", item = "Crushed Scorpions", qty = 8 },
    })
    killQuest(8632, "firstobservatory", {
        { monster = "Astra Leo", item = "Lions Slain", qty = 8 },
    })
    mapItemQuest(8633, "firstobservatory", { 10084 }, {
        { monster = "Ancient Turret", item = "Turrets Destroyed", qty = 8 },
    })
    mapItemQuest(8634, "firstobservatory", { 10085 })
    killQuest(8635, "firstobservatory", {
        { monster = "Ancient Creature", item = "Creatures Hunted", qty = 8 },
    })
    mapItemQuest(8636, "firstobservatory", { 10086, 10087 })
    killQuest(8637, "firstobservatory", {
        { monster = "Ancient Turret", item = "Turret Parts", qty = 5 },
        { monster = "Ancient Creature", item = "Creature Limbs", qty = 5 },
    })
    mapItemQuest(8638, "firstobservatory", { 10088, 10089 })
    mapItemQuest(8639, "firstobservatory", { 10090 })
    killQuest(8640, "firstobservatory", {
        { monster = "Empress’ Finger", item = "Alprecha's Test Passed",
          qty = 1 },
    })

    if not statusCompleted(8641) then
        local q = accept(8641)
        if q then
            local ok, err = Shared.huntItem("firstobservatory", {
                monster = "Ancient Turret", item = "Turret Pieces", qty = 12,
            })
            if not ok then
                error("FirstObservatory: quest 8641 hunt Turret Pieces failed: "
                    .. tostring(err), 0)
            end
            ok, err = Shared.huntItem("firstobservatory", {
                monster = "Empress’ Finger", item = "Alprecha Observed",
                qty = 1,
            })
            if not ok then
                error("FirstObservatory: quest 8641 hunt Alprecha Observed "
                    .. "failed: " .. tostring(err), 0)
            end
            ok, err = Shared.huntItem("firstobservatory", {
                monster = "Ancient Creature", item = "Creature Samples",
                qty = 6,
            })
            if not ok then
                error("FirstObservatory: quest 8641 hunt Creature Samples "
                    .. "failed: " .. tostring(err), 0)
            end
            turnIn(q)
        end
    end
    print("FirstObservatory: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
