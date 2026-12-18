--- name: Shadowsong
--- keywords: story, shadows of war, shadowsong, mozard, oh'garr

-- Shadowsong, ported from CoreSoW.Shadowsong.
-- Quests 7340-7348 earn the Shadow Medals and stop the music
-- in Shadowsong.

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
        error("Shadowsong: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Shadowsong: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Shadowsong: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Shadowsong: " .. tostring(err), 0) end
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
            error("Shadowsong: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Shadowsong: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end


local function run()
    if completedBefore(7348) then
        print("Shadowsong: already complete")
        return
    end

    killQuest(7340, "shadowsong", {
        { monster = "Shadowflame Troll", item = "Shadow Medal", qty = 5 },
    })
    killQuest(7341, "shadowsong", {
        { monster = "Tune-A-Fish", item = "Possibly A Clue?", qty = 3 },
    })
    killQuest(7342, "shadowsong", {
        { monster = "Beatle", item = "Guitar Strings", qty = 5 },
    })
    killQuest(7343, "shadowsong", {
        { monster = "Shattered Crystal", item = "Crystal Fragment", qty = 5 },
    })
    killQuest(7344, "shadowsong", {
        { monster = "Shadowflame Ur-Troll", item = "Mega Shadow Medal", qty = 3 },
    })
    killQuest(7345, "shadowsong", {
        { monster = "Mozard", item = "New Composition", qty = 5 },
    })
    killQuest(7346, "shadowsong", {
        { monster = "Pachelbel's Cannon", item = "Thunderous Percussion", qty = 5 },
    })
    killQuest(7347, "shadowsong", {
        { monster = "Mozard", item = "Rare Composition", qty = 3 },
    })
    killQuest(7348, "shadowsong", {
        { monster = "Oh'Garr", item = "Oh'Garr Defeated", qty = 1 },
    })
    print("Shadowsong: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
