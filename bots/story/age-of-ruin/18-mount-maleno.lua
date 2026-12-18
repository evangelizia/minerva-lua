--- name: Mount Maleno
--- keywords: story, age of ruin, mount maleno, mountmaleno, idalion

-- Mount Maleno, ported from CoreAOR.MountMaleno.
-- Quests 10359-10368 run in mountmaleno, ending at Idalion.
-- Fights with the equipped class; Skua's Farm and Solo class
-- swaps are not ported.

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
        error("MountMaleno: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("MountMaleno: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("MountMaleno: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("MountMaleno: " .. tostring(err), 0) end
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
            error("MountMaleno: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("MountMaleno: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(10368) then
        print("MountMaleno: already complete")
        return
    end

    mapItemQuest(10359, "mountmaleno", { 14805 }, {
        { monster = "Soul Raven", item = "Soul Song", qty = 15 },
    })

    killQuest(10360, "mountmaleno", {
        { monster = "Maleno Match", item = "Putrefied Stone", qty = 18 },
    })

    mapItemQuest(10361, "mountmaleno", { 14806, 14807 })

    completeQuest(10362, "mountmaleno", {
        { monster = "Soul Raven", item = "Soul Feather", qty = 6 },
        { monster = "Maleno Match", item = "Burnt Letters", qty = 9 },
    })

    mapItemQuest(10363, "mountmaleno", { 14808, 14809 })

    mapItemQuest(10364, "mountmaleno", { 14810 }, {
        { monster = "Maleno Elemental", item = "Maleno Steel", qty = 6 },
    })
    mapItemQuest(10365, "mountmaleno", { 14811 }, {
        { monster = "Draconian Bandit", item = "Putrefied Scale", qty = 15 },
    })

    mapItemQuest(10366, "mountmaleno", { 14812 })

    completeQuest(10367, "mountmaleno", {
        { monster = "Draconian Bandit", item = "Fused Hoard Coins", qty = 9 },
        { monster = "Maleno Elemental", item = "Black Lead", qty = 3 },
    })

    killQuest(10368, "mountmaleno", {
        { monster = "Idalion", item = "Idalion Defeated", qty = 1 },
    })

    print("MountMaleno: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
