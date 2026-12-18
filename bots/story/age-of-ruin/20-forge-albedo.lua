--- name: Forge Albedo
--- keywords: story, age of ruin, forge albedo, forgealbedo, flame of albedo

-- Forge Albedo, ported from CoreAOR.ForgeAlbedo.
-- Quests 10413-10422 run in forgealbedo, ending at the Flame of
-- Albedo. Fights with the equipped class; Skua's Farm and Solo
-- class swaps are not ported.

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
        error("ForgeAlbedo: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ForgeAlbedo: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ForgeAlbedo: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ForgeAlbedo: " .. tostring(err), 0) end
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
            error("ForgeAlbedo: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ForgeAlbedo: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(10422) then
        print("ForgeAlbedo: already complete")
        return
    end

    killQuest(10413, "forgealbedo", {
        { monster = "Albedo Elemental", item = "Elemental Spark", qty = 6 },
    })

    mapItemQuest(10414, "forgealbedo", { 14959, 14960, 14961 })

    mapItemQuest(10415, "forgealbedo", { 14962 }, {
        { monster = "Defensive Turret", item = "Turret Logic Module", qty = 18 },
    })
    mapItemQuest(10416, "forgealbedo", { 14963 }, {
        { monster = "Runehawk Husk", item = "Runehawk Student ID", qty = 12 },
    })
    mapItemQuest(10417, "forgealbedo", { 14964 }, {
        { monster = "Collapsed Husk", item = "Husk's Stained ID", qty = 3 },
    })

    killQuest(10418, "forgealbedo", {
        { monster = "Albedo Match", item = "Calcified Ash", qty = 18 },
    })
    killQuest(10419, "forgealbedo", {
        { monster = "Defense Droid", item = "Droid Logic Module", qty = 12 },
    })

    mapItemQuest(10420, "forgealbedo", { 14965 }, {
        { monster = "Defensive Turret", item = "Blastproof Shell", qty = 12 },
    })

    completeQuest(10421, "forgealbedo", {
        { monster = "Defensive Turret", item = "Active Fuel Cell", qty = 6 },
        { monster = "Defense Droid", item = "Rapid Cooling Fluid", qty = 9 },
    })

    killQuest(10422, "forgealbedo", {
        { monster = "Flame of Albedo", item = "Flame of Albedo Defeated", qty = 1 },
    })

    print("ForgeAlbedo: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
