--- name: BrightForestPast
--- keywords: story, shadows of chaos, brightforestpast, bright forest past, time wraith, twisted treeant

-- BrightForestPast, ported from CoreSoC.BrightForestPast.
-- Quests 7759-7766 in brightforestpast. Skua pins 7764-7765 to
-- cell r8 (Pad Left), hunting the Twisted Treeant and Treeant
-- there; the cell steps below do the same.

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
        error("BrightForestPast: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("BrightForestPast: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("BrightForestPast: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("BrightForestPast: " .. tostring(err), 0) end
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
            error("BrightForestPast: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("BrightForestPast: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(7766) then
        print("BrightForestPast: already complete")
        return
    end

    killQuest(7759, "brightforestpast", {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 10 },
    })
    mapItemQuest(7760, "brightforestpast", { 7753 }, {
        { monster = "Spacetime Energy", item = "Spacetime Gathered", qty = 6 },
    })
    mapItemQuest(7761, "brightforestpast", { 7756 })
    killQuest(7762, "brightforestpast", {
        { monster = "Undead Minion", item = "Heart of Evil", qty = 8 },
    })
    killQuest(7763, "brightforestpast", {
        { monster = "Undead Minion", item = "Elemental Evil", qty = 8 },
    })
    killQuest(7764, "brightforestpast", {
        { cell = "r8", pad = "Left", monster = "Twisted Treeant",
          item = "Twisted Treeant Slain", qty = 10 },
    })
    mapItemQuest(7765, "brightforestpast", { 7757 }, {
        { cell = "r8", pad = "Left", monster = "Treeant",
          item = "Purified Oil", qty = 8 },
    })
    mapItemQuest(7766, "brightforestpast", { 7758 })
    print("BrightForestPast: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
