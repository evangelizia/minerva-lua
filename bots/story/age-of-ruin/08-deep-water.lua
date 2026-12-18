--- name: Deep Water
--- keywords: story, age of ruin, deep water, trench observatory, lady noelle

-- Deep Water, ported from CoreAOR.DeepWater.
-- Quests 9329-9338 work through the Trench Observatory
-- and defeat Lady Noelle.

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
        error("DeepWater: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DeepWater: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DeepWater: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("DeepWater: " .. tostring(err), 0) end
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
        local ok, err = Shared.huntItem(map, need, { quest = q })
        if not ok then
            error("DeepWater: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DeepWater: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9338) then
        print("DeepWater: already complete")
        return
    end

    mapItemQuest(9329, "trenchobserve", { 11975 }, {
        { monster = "Venerated Wraith", item = "Wraith I.D Card", qty = 8 },
    })
    mapItemQuest(9330, "trenchobserve", { 11976 }, {
        { monster = "Seabase Turret", item = "Turret Screws", qty = 8 },
    })
    mapItemQuest(9331, "trenchobserve", { 11977 })
    killQuest(9332, "trenchobserve", {
        { monster = "Venerated Wraith", item = "Wraith Exorcized", qty = 10 },
    })
    mapItemQuest(9333, "trenchobserve", { 11978 }, {
        { monster = "Seabase Turret", item = "Turret Disarmed", qty = 6 },
    })
    mapItemQuest(9334, "trenchobserve", { 11979, 11980, 11981 })
    killQuest(9335, "trenchobserve", {
        { monster = "Sea Spirit", item = "Spirit Bell", qty = 10 },
    })
    killQuest(9336, "trenchobserve", {
        { monster = "Necro Adipocere", item = "Coral Horn", qty = 3 },
    })
    mapItemQuest(9337, "trenchobserve", { 11982 }, {
        { monster = "Necro Adipocere", item = "Waxen Limb", qty = 3 },
        { monster = "Sea Spirit", item = "Spirit Stinger", qty = 7 },
    })
    killQuest(9338, "trenchobserve", {
        { monster = "Lady Noelle", item = "Lady Noelle Defeated", qty = 1 },
    })
    print("DeepWater: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
