--- name: Dual Plane
--- keywords: story, shadows of chaos, dual plane, dualplane, chaos duality, xiang

-- Dual Plane, ported from CoreSoC.DualPlane.
-- Quests 7561-7571 in dualplane, hunting Xiang down.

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
        error("DualPlane: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DualPlane: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DualPlane: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("DualPlane: " .. tostring(err), 0) end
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
            error("DualPlane: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DualPlane: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(7571) then
        print("DualPlane: already complete")
        return
    end

    killQuest(7561, "dualplane", {
        { monster = "Terrarsite", item = "Terrarsite Captured", qty = 10 },
    })
    killQuest(7562, "dualplane", {
        { monster = "Droognax", item = "Droognax Slain", qty = 10 },
    })
    mapItemQuest(7563, "dualplane", { 7459 })
    killQuest(7564, "dualplane", {
        { monster = "Terrarsite", item = "Terrarsite Slain", qty = 10 },
    })
    killQuest(7565, "dualplane", {
        { monster = "SpiderWing", item = "Batwings", qty = 4 },
        { monster = "Terrarsite", item = "Horns", qty = 4 },
    })
    killQuest(7566, "dualplane", {
        { monster = "Droognax", item = "Droognax Interrogated", qty = 8 },
    })
    killQuest(7567, "dualplane", {
        { monster = "Netherpit Lackey", item = "Lackey Slain", qty = 10 },
    })
    killQuest(7568, "dualplane", {
        { monster = "Netherpit Bruiser", item = "Mausoleum Key", qty = 1 },
    })
    killQuest(7569, "dualplane", {
        { monster = "Terrarsite", item = "Monsters Defeated", qty = 10 },
        { monster = "Netherpit Lackey", item = "Willing Lackey", qty = 1 },
    })
    mapItemQuest(7570, "dualplane", { 7460 })
    killQuest(7571, "dualplane", {
        { monster = "Xiang", item = "Xiang Defeated", qty = 1 },
    })
    print("DualPlane: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
