--- name: Fable Forest
--- keywords: story, fable forest, greendragon, fae, earth stone

-- Fable Forest, ported from Story/FableForest.cs. Quests
-- 3300-3313 (chain slot 146): the Cowering Zardman quests in
-- greendragon, then the Fae quests in fableforest. Quests
-- 3314-3318 share the final value and are commented out in
-- Skua's script; 3317 (Back to your Roots) is the Earth Stone
-- farm quest the Arcana Invoker merge registers directly,
-- unlocked once this chain reaches 3313.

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
        error("FableForest: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("FableForest: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("FableForest: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("FableForest: " .. tostring(err), 0) end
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
            error("FableForest: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("FableForest: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(3313) then
        print("FableForest: already complete")
        return
    end

    killQuest(3300, "greendragon", {
        { monster = "Greenguard Dragon", item = "Found Fabled Chopper", qty = 1 },
    })
    mapItemQuest(3301, "fableforest", { 2425 })
    killQuest(3302, "fableforest", {
        { monster = "Fire Elemental", item = "Fire Fragment", qty = 4 },
    })
    killQuest(3304, "fableforest", {
        { monster = "Bloodwolf", item = "Fire Fastener", qty = 4 },
    })
    killQuest(3305, "fableforest", {
        { monster = "Water Elemental", item = "Water Shard", qty = 4 },
    })
    killQuest(3306, "fableforest", {
        { monster = "Aqueevil", item = "Water Wrap", qty = 4 },
    })
    killQuest(3307, "fableforest", {
        { monster = "Earth Elemental", item = "Nature Splinter", qty = 4 },
    })
    killQuest(3308, "fableforest", {
        { monster = "Undead Satyr", item = "Nature Paste", qty = 4 },
    })
    killQuest(3309, "fableforest", {
        { monster = "Wind Elemental", item = "Wind Wedge", qty = 4 },
    })
    killQuest(3310, "fableforest", {
        { monster = "Forest Fury", item = "Wind Wrapping", qty = 4 },
    })
    mapItemQuest(3311, "fableforest", { 2424 })
    killQuest(3313, "fableforest", {
        { monster = "Forest Guardian", item = "Confronted Forest Guardian", qty = 1 },
    })
    print("FableForest: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
