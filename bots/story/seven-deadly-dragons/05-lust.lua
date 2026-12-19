--- name: Lust
--- keywords: story, seven deadly dragons, lust, lascivia, killek

-- Lust, ported from Core7DD.Lust.
-- Quests 5961-5976 in lust, taking down Killek Deadchewer.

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
        error("Lust: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Lust: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Lust: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Lust: " .. tostring(err), 0) end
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
            error("Lust: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Lust: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5976) then
        print("Lust: already complete")
        return
    end

    killQuest(5961, "lust", {
        { monster = "Devoted Admirer", item = "Devoted Admirers Defeated", qty = 10 },
    })
    mapItemQuest(5962, "lust", { 5405, 5406, 5407, 5408, 5409 })
    killQuest(5963, "lust", {
        { monster = "Golden Vase", item = "Eau de Lascivia", qty = 8 },
    })
    killQuest(5964, "lust", {
        { monster = "Enamored Guard", item = "Dragonscale Leather", qty = 6 },
    })
    mapItemQuest(5965, "lust", { 5410, 5411 }, {
        { monster = "Devoted Admirer", item = "Spell Broken", qty = 8 },
    })
    killQuest(5966, "lust", {
        { monster = "Enamored Guard", item = "Cage Key", qty = 5 },
    })
    mapItemQuest(5967, "lust", { 5412 })
    mapItemQuest(5968, "lust", { 5413 }, {
        { monster = "Elite Guard", item = "Elite Guards Defeated", qty = 9 },
    })
    mapItemQuest(5969, "lust", { 5414 }, {
        { monster = "Viscyra", item = "Viscyra's Key", qty = 1 },
    })
    killQuest(5970, "lust", {
        { monster = "Lascivia", item = "Lascivia Slain", qty = 1 },
    })
    killQuest(5971, "lust", {
        { monster = "Elite Guard", item = "Cooperative Drakel Found", qty = 1 },
    })
    killQuest(5972, "lust", {
        { monster = "Golden Vase", item = "Gold Vase", qty = 1 },
        { monster = "Golden Vase", item = "Lascivia's \"Smell-Good\"", qty = 5 },
    })
    killQuest(5973, "lust", {
        { monster = "Devoted Admirer", item = "Leather Scraps", qty = 10 },
    })
    mapItemQuest(5974, "lust", { 5415 }, {
        { monster = "Elite Guard", item = "Special Energy Drink", qty = 3 },
    })
    mapItemQuest(5975, "lust", { 5416, 5417 })
    killQuest(5976, "lust", {
        { monster = "Killek Deadchewer", item = "Killek Defeated", qty = 1 },
    })
    print("Lust: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
