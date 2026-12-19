--- name: Pride
--- keywords: story, seven deadly dragons, pride, valsarian, energy dragon

-- Pride, ported from Core7DD.Pride.
-- Quests 5917-5926 in pride, defeating Valsarian.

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
        error("Pride: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Pride: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Pride: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Pride: " .. tostring(err), 0) end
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
        local ok, err = Shared.huntItem(map, need, { timeout = false })
        if not ok then
            error("Pride: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Pride: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5926) then
        print("Pride: already complete")
        return
    end

    killQuest(5917, "pride", {
        { monster = "Storm Drakel", item = "Drakel Defeated", qty = 10 },
    })
    killQuest(5918, "pride", {
        { monster = "Ball Lightning", item = "Ball Lightning Destroyed", qty = 7 },
    })
    killQuest(5919, "pride", {
        { monster = "Rubber Treeant", item = "Treeant Rubber", qty = 6 },
    })
    killQuest(5920, "pride", {
        { monster = "Cellar Guard", item = "Cellar Key", qty = 1 },
    })
    mapItemQuest(5921, "pride", { 5351, 5352 })
    mapItemQuest(5922, "pride", { 5353 }, {
        { monster = "Storm Drakel", item = "Electric Prod", qty = 8 },
    })
    mapItemQuest(5923, "pride", { 5354 }, {
        { monster = "Drakel Guard", item = "Drakel Key", qty = 4 },
    })
    mapItemQuest(5924, "pride", { 5355 }, {
        { monster = "Elite Guard", item = "Gate Key", qty = 1 },
    })
    mapItemQuest(5925, "pride", { 5356 }, {
        { monster = "Storm Drakel", item = "Storm Drakel Slain", qty = 12 },
    })
    killQuest(5926, "pride", {
        { monster = "Valsarian", item = "Valsarian Slain", qty = 1 },
    })
    print("Pride: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
