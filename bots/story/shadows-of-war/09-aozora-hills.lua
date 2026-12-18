--- name: Aozora Hills
--- keywords: story, shadows of war, aozora hills, hasu, kijimuna

-- Aozora Hills, ported from CoreSoW.AozoraHills.
-- Quests 7050-7062 gather offerings, attune the lantern spirits
-- and defeat Grandmother Hasu.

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
        error("AozoraHills: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("AozoraHills: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("AozoraHills: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("AozoraHills: " .. tostring(err), 0) end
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
            error("AozoraHills: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("AozoraHills: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(7062) then
        print("AozoraHills: already complete")
        return
    end

    mapItemQuest(7050, "aozorahills", { 6643, 6644 }, {
        { monster = "Reishi", item = "Fresh Truffles", qty = 5 },
    })
    mapItemQuest(7051, "aozorahills", { 6645 })
    killQuest(7052, "aozorahills", {
        { monster = "Aozora Kijimuna", item = "Kijimuna Slain", qty = 10 },
    })
    killQuest(7053, "aozorahills", {
        { monster = "Osanshouo", item = "Osanshouo Slain", qty = 1 },
    })
    killQuest(7054, "aozorahills", {
        { monster = "Kosenjobi", item = "Spectral Flame", qty = 6 },
    })
    mapItemQuest(7055, "aozorahills", { 6646 }, {
        { monster = "Fuyurei", item = "Fuyurei Ki", qty = 8 },
    })
    mapItemQuest(7056, "aozorahills", { 6647 })
    mapItemQuest(7057, "aozorahills", { 6648 }, {
        { monster = "Aozora Kijimuna", item = "Kijimuna Ki", qty = 8 },
    })
    mapItemQuest(7058, "aozorahills", { 6649 })
    mapItemQuest(7059, "aozorahills", { 6650 }, {
        { monster = "Reishi", item = "Reishi Ki", qty = 8 },
    })
    mapItemQuest(7060, "aozorahills", { 6651 })
    killQuest(7061, "aozorahills", {
        { monster = "Kosenjobi", item = "Brightest Black Flame", qty = 8 },
    })
    killQuest(7062, "aozorahills", {
        { monster = "Ghostly Hasu", item = "Defeat Ghostly Hasu", qty = 1 },
    })
    print("AozoraHills: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
