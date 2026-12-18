--- name: Castle Eblana
--- keywords: story, age of ruin, castle eblana, castleeblana, warden indradeep

-- Castle Eblana, ported from CoreAOR.Castleeblana.
-- Quests 9732-9741 defend Castle Eblana against the Skye
-- warriors and Warden Indradeep.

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
        error("CastleEblana: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("CastleEblana: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("CastleEblana: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("CastleEblana: " .. tostring(err), 0) end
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
            error("CastleEblana: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("CastleEblana: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9741) then
        print("CastleEblana: already complete")
        return
    end

    killQuest(9732, "castleeblana", {
        { monster = "Skye Warrior", item = "Interlaced Charm", qty = 15 },
    })
    mapItemQuest(9733, "castleeblana", { 13202, 13203 })
    killQuest(9734, "castleeblana", {
        { monster = "Skye Executor", item = "Mini Lightning Rod", qty = 5 },
    })
    mapItemQuest(9735, "castleeblana", { 13204 }, {
        { monster = "Skye Warrior", item = "Warrior's Shockstone", qty = 6 },
        { monster = "Skye Executor", item = "Executor's Shockstone", qty = 9 },
    })
    killQuest(9736, "castleeblana", {
        { monster = "Bananach Raven", item = "Raven's Tear", qty = 15 },
    })
    mapItemQuest(9737, "castleeblana", { 13205 }, {
        { monster = "Fear Gorta", item = "Gorta Rag", qty = 10 },
    })
    mapItemQuest(9738, "castleeblana", { 13206 }, {
        { monster = "Fear Gorta", item = "Hunger Leaves", qty = 9 },
        { monster = "Bananach Raven", item = "Electrified Feather", qty = 9 },
    })
    mapItemQuest(9739, "castleeblana", { 13207, 13208 })
    killQuest(9740, "castleeblana", {
        { monster = "Skye Warrior", item = "Tarnished Steel", qty = 18 },
    })
    killQuest(9741, "castleeblana", {
        { monster = "Warden Indradeep", item = "Indradeep Defeated", qty = 1 },
    })
    print("CastleEblana: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
