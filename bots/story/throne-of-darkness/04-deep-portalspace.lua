--- name: Deep Portalspace
--- keywords: story, throne of darkness, deep portalspace, tachyon, svelgr

-- Deep Portalspace (member), ported from CoreToD.DeepSpace.
-- Quests 5068-5083 cross the Tachyon wastes to the
-- Megaportal and Svelgr.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local POTION_SHOP = 2467
local POTION_NAME = "Bananach's Last Will"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("DeepSpace: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DeepSpace: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DeepSpace: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("DeepSpace: " .. tostring(err), 0) end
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
            error("DeepSpace: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DeepSpace: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




-- Chain quests whose item arrives on accept (offerings, arena tokens):
-- wait for readiness instead of turning in blind.
local function offeringQuest(id)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= 30000 then
            error("DeepSpace: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5083) then
        print("DeepSpace: already complete")
        return
    end
    if not engine.player.upgraded then
        print("DeepSpace: member only, skipped")
        return
    end

    mapItemQuest(5068, "tachyon", { 4446 }, {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 2 },
        { monster = "Timestream Rider", item = "Timestream Rider Defeated", qty = 1 },
    })
    killQuest(5069, "tachyon", {
        { monster = "Spacetime Anomaly", item = "Time Vortex Energy", qty = 15 },
    })
    mapItemQuest(5072, "tachyon", { 4447 }, {
        { monster = "Sandshark", item = "Sand Shark Scales", qty = 3 },
        { monster = "Bupers Camel", item = "Tuft of Camel Fur", qty = 3 },
    })
    mapItemQuest(5073, "tachyon", { 4448 })
    mapItemQuest(5074, "tachyon", { 4449 }, {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 2 },
        { monster = "Timestream Rider", item = "Timestream Rider Defeated", qty = 1 },
    })
    killQuest(5075, "tachyon", {
        { monster = "Medusoid", item = "Void Crystal", qty = 6 },
    })
    mapItemQuest(5076, "tachyon", { 4450, 4451 }, {
        { monster = "Jungle Tog", item = "Tog Droppings", qty = 4 },
        { monster = "Jungle Fury", item = "Fury Feathers", qty = 4 },
    })
    mapItemQuest(5077, "tachyon", { 4452 })
    mapItemQuest(5078, "tachyon", { 4453 }, {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 2 },
        { monster = "Timestream Rider", item = "Timestream Rider Defeated", qty = 1 },
    })
    killQuest(5079, "tachyon", {
        { monster = "Void Serpent", item = "Void Serpent Venom", qty = 10 },
    })
    mapItemQuest(5080, "tachyon", { 4454 }, {
        { monster = "Ice Wolf", item = "Ice Wolf Shard", qty = 4 },
        { monster = "Polar Elemental", item = "Elemental Snow Mold", qty = 4 },
    })
    mapItemQuest(5081, "tachyon", { 4455 })
    mapItemQuest(5082, "tachyon", { 4456 })
    killQuest(5083, "tachyon", {
        { monster = "Svelgr the Devourer",
          item = "Svelgr the Devourer Defeated", qty = 1 },
    })
    print("DeepSpace: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
