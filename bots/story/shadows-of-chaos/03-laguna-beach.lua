--- name: Laguna Beach
--- keywords: story, shadows of chaos, laguna beach, lagunabeach, heart of chaos

-- Laguna Beach, ported from CoreSoC.LagunaBeach.
-- Quests 7690-7700 in lagunabeach, following the ShadowChaos
-- pirates to the island's heart.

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
        error("LagunaBeach: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("LagunaBeach: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("LagunaBeach: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("LagunaBeach: " .. tostring(err), 0) end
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
            error("LagunaBeach: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("LagunaBeach: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(7700) then
        print("LagunaBeach: already complete")
        return
    end

    killQuest(7690, "lagunabeach", {
        { monster = "Flying Fisheye", item = "Flying Fisheye Slain", qty = 9 },
    })
    mapItemQuest(7691, "lagunabeach", { 7636 })
    killQuest(7692, "lagunabeach", {
        { monster = "ShadowChaos Brigand", item = "Minion Defeated", qty = 8 },
    })
    mapItemQuest(7693, "lagunabeach", { 7637 }, {
        { monster = "Chaos Kelp", item = "Kelp Sample", qty = 8 },
    })
    killQuest(7694, "lagunabeach", {
        { monster = "ShadowChaos Brigand", item = "Brigand Defeated", qty = 10 },
    })
    killQuest(7695, "lagunabeach", {
        { monster = "Flying Fisheye", item = "Shadowchaos Sample", qty = 8 },
    })
    mapItemQuest(7696, "lagunabeach", { 7638, 7639 })
    killQuest(7697, "lagunabeach", {
        { monster = "ShadowChaos Brigand", item = "Tunnel Cleared", qty = 10 },
    })
    mapItemQuest(7698, "lagunabeach", { 7640 }, {
        { monster = "ShadowChaos Gunner", item = "Grenade", qty = 5 },
    })
    killQuest(7699, "lagunabeach", {
        { monster = "Heart of Chaos", item = "Heart of the Island Slain", qty = 1 },
    })
    killQuest(7700, "lagunabeach", {
        { monster = "Flying Fisheye", item = "Chaos-ShadowFlame Sample", qty = 15 },
    })
    print("LagunaBeach: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
