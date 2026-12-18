--- name: Darkon's Garden
--- keywords: story, elegy of madness, darkon, garden, darkon garden, bunnies

-- Darkon's Garden, ported from DarkonGarden.StoryLine (the
-- Elegy folder's separate prelude; CompleteCoreAstravia does
-- not call it). Quests 7485-7494 in the Garden.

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
        error("DarkonGarden: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DarkonGarden: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DarkonGarden: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("DarkonGarden: " .. tostring(err), 0) end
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
            error("DarkonGarden: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DarkonGarden: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(7494) then
        print("DarkonGarden: already complete")
        return
    end

    mapItemQuest(7485, "garden", { 7324 })
    killQuest(7486, "garden", {
        { monster = "Creature 343", item = "Rabbit Food", qty = 8 },
    })
    mapItemQuest(7487, "garden", { 7325 })
    killQuest(7488, "garden", {
        { monster = "Creature 83", item = '"Rabbit" Culled', qty = 10 },
    })
    killQuest(7489, "garden", {
        { monster = "Creature 343", item = "Tasty Leaves", qty = 10 },
    })
    killQuest(7490, "garden", {
        { monster = "Creature 72", item = "Squidbunny Ink", qty = 9 },
    })
    killQuest(7491, "garden", {
        { monster = "Creature 83", item = "Cinnamon Scone", qty = 6 },
    })
    mapItemQuest(7492, "garden", { 7326 }, {
        { monster = "Creature 35", item = "Mutated Tongue", qty = 5 },
    })
    mapItemQuest(7493, "garden", { 7327 })
    killQuest(7494, "garden", {
        { monster = "Creature 12", item = "Creature 12 Slain", qty = 1 },
    })
    print("DarkonGarden: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
