--- name: Twilight Zone
--- keywords: story, age of ruin, twilight zone, twilightzone, leviathan

-- Twilight Zone, ported from CoreAOR.TwilightZone.
-- Quests 9258-9268 deal with the Twilight Zone's creatures
-- and the Leviathan.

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
        error("TwilightZone: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("TwilightZone: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("TwilightZone: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("TwilightZone: " .. tostring(err), 0) end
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
            error("TwilightZone: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("TwilightZone: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9268) then
        print("TwilightZone: already complete")
        return
    end

    killQuest(9258, "twilightzone", {
        { monster = "Whale Louse", item = "Louse Bagged", qty = 8 },
    })
    killQuest(9259, "twilightzone", {
        { monster = "Polymelia Lamprey", item = "Lamprey Tendril", qty = 8 },
    })
    mapItemQuest(9260, "twilightzone", { 11749, 11750 })
    killQuest(9261, "twilightzone", {
        { monster = "Whale Louse", item = "Louse Antennae", qty = 6 },
        { monster = "Polymelia Lamprey", item = "Lamprey Tooth", qty = 6 },
    })
    mapItemQuest(9262, "twilightzone", { 11751, 11752 })
    killQuest(9263, "twilightzone", {
        { monster = "Decay Spirit", item = "Spirit Calmed", qty = 9 },
    })
    killQuest(9264, "twilightzone", {
        { monster = "Ice Guardian", item = "Guardian Quelled", qty = 9 },
    })
    mapItemQuest(9265, "twilightzone", { 11753, 11754, 11755 })
    killQuest(9266, "twilightzone", {
        { monster = "Decay Spirit", item = "Spirit Restrained", qty = 7 },
        { monster = "Ice Guardian", item = "Guardian Restrained", qty = 7 },
    })
    killQuest(9267, "twilightzone", {
        { monster = "Leviathan", item = "Leviathan Fought", qty = 1 },
    })
    mapItemQuest(9268, "twilightzone", { 11756 })
    print("TwilightZone: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
