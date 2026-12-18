--- name: Timekeep
--- keywords: story, shadows of war, timekeep, mumbler, mal-formed gar

-- Timekeep, ported from CoreSoW.Timekeep.
-- Quests 8803-8813 work through the Timekeep's odd jobs
-- until Gar resigns.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Timekeep: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Timekeep: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Timekeep: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Timekeep: " .. tostring(err), 0) end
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
            error("Timekeep: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Timekeep: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(8813) then
        print("Timekeep: already complete")
        return
    end

    mapItemQuest(8803, "timekeep", { 10455, 10456, 10457 })
    killQuest(8804, "timekeep", {
        { monster = "Decaying Locust", item = "Locust Husk", qty = 7 },
    })
    killQuest(8805, "timekeep", {
        { monster = "Distorted Imp", item = "Imp Captured", qty = 7 },
    })
    mapItemQuest(8806, "timekeep", { 10458 })
    killQuest(8807, "timekeep", {
        { monster = "Mana-Burdened Mage", item = "Mage Silenced", qty = 7 },
    })
    mapItemQuest(8808, "timekeep", { 10459, 10460 })
    killQuest(8809, "timekeep", {
        { monster = "Mumbler", item = "Mumbler Destroyed", qty = 7 },
    })
    killQuest(8810, "timekeep", {
        { monster = "Distorted Imp", item = "Imp Bones", qty = 7 },
        { monster = "Mana-Burdened Mage", item = "Mage Quelled", qty = 7 },
    })
    killQuest(8811, "timekeep", {
        { monster = "Mumbler", item = "Mumbler Crushed", qty = 7 },
        { monster = "Decaying Locust", item = "Locust Smashed", qty = 7 },
    })
    killQuest(8812, "timekeep", {
        { monster = "Mal-formed Gar", item = "Mal-formed Gar Defeated", qty = 1 },
    })
    killQuest(8813, "timekeep", {
        { monster = "Mal-formed Gar", item = "Gar's Resignation Letter", qty = 1 },
        { monster = "Mumbler", item = "Mumbler Drool", qty = 8 },
        { monster = "Decaying Locust", item = "Locust Wings", qty = 8 },
    })
    print("Timekeep: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
