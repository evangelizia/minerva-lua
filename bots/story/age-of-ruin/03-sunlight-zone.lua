--- name: Sunlight Zone
--- keywords: story, age of ruin, sunlight zone, sunlightzone, marine snow

-- Sunlight Zone, ported from CoreAOR.SunlightZone.
-- Quests 9242-9251 clean up the Sunlight Zone's blight and
-- illusions.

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
        error("SunlightZone: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("SunlightZone: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("SunlightZone: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("SunlightZone: " .. tostring(err), 0) end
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
            error("SunlightZone: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("SunlightZone: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9251) then
        print("SunlightZone: already complete")
        return
    end

    killQuest(9242, "sunlightzone", {
        { monster = "Blighted Water", item = "Stale Seawater", qty = 8 },
    })
    killQuest(9243, "sunlightzone", {
        { monster = "Spectral Jellyfish", item = "Jelly Bells", qty = 8 },
    })
    mapItemQuest(9244, "sunlightzone", { 11705, 11706 }, {
        { monster = "Blighted Water", item = "Mopped Water", qty = 6 },
    })
    mapItemQuest(9245, "sunlightzone", { 11707 }, {
        { monster = "Spectral Jellyfish", item = "Jelly Filling", qty = 6 },
    })
    killQuest(9246, "sunlightzone", {
        { monster = "Spectral Jellyfish", item = "Stinging Tentacles", qty = 6 },
        { monster = "Blighted Water", item = "Grainy Water", qty = 6 },
    })
    mapItemQuest(9247, "sunlightzone", { 11708, 11709, 11710 })
    mapItemQuest(9248, "sunlightzone", { 11711 }, {
        { monster = "Astravian Illusion", item = "Astravian Dispelled", qty = 10 },
    })
    mapItemQuest(9249, "sunlightzone", { 11712 }, {
        { monster = "Infernal Illusion", item = "Infernal Dispelled", qty = 10 },
    })
    mapItemQuest(9250, "sunlightzone", { 11713 }, {
        { monster = "Seraphic Illusion", item = "Seraph Dispelled", qty = 10 },
    })
    killQuest(9251, "sunlightzone", {
        { monster = "Marine Snow", item = "Marine Snow Defeated", qty = 1 },
    })
    print("SunlightZone: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
