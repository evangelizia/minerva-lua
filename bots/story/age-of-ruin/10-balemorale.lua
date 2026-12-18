--- name: Balemorale
--- keywords: story, age of ruin, balemorale, queen victoria, skye

-- Balemorale, ported from CoreAOR.Balemorale.
-- Quests 9719-9729 search Balemorale and defeat Queen Victoria.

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
        error("Balemorale: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Balemorale: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Balemorale: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Balemorale: " .. tostring(err), 0) end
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
            error("Balemorale: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Balemorale: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9729) then
        print("Balemorale: already complete")
        return
    end

    mapItemQuest(9719, "balemorale", { 12933 })
    killQuest(9720, "balemorale", {
        { monster = "Lightguard Paladin", item = "Paladin's Notes", qty = 15 },
    })
    killQuest(9721, "balemorale", {
        { monster = "Noble's Knight", item = "Knight's Key", qty = 1 },
    })
    mapItemQuest(9722, "balemorale", { 13177, 13178 })
    mapItemQuest(9723, "balemorale", { 13179, 13180 }, {
        { monster = "Chaos Spider", item = "Spider Legs", qty = 128 },
    })
    killQuest(9724, "balemorale", {
        { cell = "r13", pad = "Left", item = "Chaotic Shard", qty = 50 },
    })
    mapItemQuest(9725, "balemorale", { 13181, 13182 })
    mapItemQuest(9726, "balemorale", { 13183 }, {
        { monster = "Chaos Spider", item = "Chaotic Venom", qty = 9 },
        { monster = "Chaos Crystal", item = "Violet Core", qty = 9 },
    })
    killQuest(9727, "balemorale", {
        { monster = "Skye Warrior", item = "Energy Rune", qty = 18 },
    })
    mapItemQuest(9728, "balemorale", { 13184, 13185 })
    killQuest(9729, "balemorale", {
        { monster = "Queen Victoria", item = "Queen Victoria Defeated", qty = 1 },
    })
    print("Balemorale: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
