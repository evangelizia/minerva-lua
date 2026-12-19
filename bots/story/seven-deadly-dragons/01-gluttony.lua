--- name: Gluttony
--- keywords: story, seven deadly dragons, gluttony, glutus, fire dragon

-- Gluttony, ported from Core7DD.Gluttony.
-- Quests 5903-5915 in gluttony, hunting Glutus down twice.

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
        error("Gluttony: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Gluttony: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Gluttony: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Gluttony: " .. tostring(err), 0) end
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
            error("Gluttony: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Gluttony: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5915) then
        print("Gluttony: already complete")
        return
    end

    killQuest(5903, "gluttony", {
        { monster = "Glutus", item = "Fight Glutus", qty = 1 },
    })
    killQuest(5904, "gluttony", {
        { monster = "Mucus", item = "Dragon Mucus", qty = 7 },
    })
    mapItemQuest(5905, "gluttony", { 5346 }, {
        { monster = "Skeletal Slayer", item = "Nice Long Bones", qty = 10 },
    })
    mapItemQuest(5906, "gluttony", { 5344 })
    mapItemQuest(5907, "gluttony", { 5345 })
    mapItemQuest(5908, "gluttony", { 5347 }, {
        { cell = "r7", pad = "Left", monster = "Bowel Worm",
          item = "Agitated Bowel Worm", qty = 10 },
    })
    killQuest(5909, "gluttony", {
        { cell = "r6", pad = "Left", monster = "Bile",
          item = "Falgar's Bones", qty = 9 },
    })
    mapItemQuest(5910, "gluttony", { 5348 }, {
        { monster = "Skeletal Slayer", item = "Replacement Eyes", qty = 2 },
    })
    killQuest(5911, "gluttony", {
        { monster = "Bowel Worm", item = "Bowel Worm Slain", qty = 5 },
        { monster = "Bile", item = "Bile Slain", qty = 5 },
    })
    mapItemQuest(5912, "gluttony", { 5349 })
    killQuest(5913, "gluttony", {
        { monster = "Giant Tapeworm", item = "Falgar's Key", qty = 1 },
    })
    mapItemQuest(5914, "gluttony", { 5350 })
    killQuest(5915, "gluttony", {
        { monster = "Deflated Glutus", item = "Glutus Slain", qty = 1 },
    })
    print("Gluttony: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
