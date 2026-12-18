--- name: Timestream War
--- keywords: story, shadows of war, timestream war, streamwar, second speaker

-- Timestream War, ported from CoreSoW.TimestreamWar.
-- Quests 8814-8819 fight the Timestream War in Streamwar.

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
        error("TimestreamWar: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("TimestreamWar: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("TimestreamWar: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("TimestreamWar: " .. tostring(err), 0) end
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
            error("TimestreamWar: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("TimestreamWar: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(8819) then
        print("TimestreamWar: already complete")
        return
    end

    killQuest(8814, "streamwar", {
        { monster = "Decaying Locust", item = "Timestream Medal", qty = 5 },
    })
    killQuest(8816, "streamwar", {
        { monster = "Mumbler", item = "Temporal Residue", qty = 3 },
    })
    killQuest(8817, "streamwar", {
        { monster = "Decaying Locust", item = "Mana Secretion", qty = 5 },
    })
    killQuest(8818, "streamwar", {
        { monster = "False Wyvern", item = "Vestigial Wings", qty = 2 },
    })
    killQuest(8819, "streamwar", {
        { monster = "Second Speaker", item = "Vanquish Second Speaker", qty = 1 },
    })
    print("TimestreamWar: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
