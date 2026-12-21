--- name: Shatterglass Maze
--- keywords: story, throne of darkness, shatterglass maze, hedgemaze, minotaur

-- Shatterglass Maze, ported from CoreToD.ShatterGlassMaze.
-- Quests 5298-5313 escape the hedge maze and defeat the
-- Resurrected Minotaur.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local POTION_SHOP = 2467
local POTION_NAME = "Bananach's Last Will"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("ShatterGlass: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ShatterGlass: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ShatterGlass: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("ShatterGlass: " .. tostring(err), 0) end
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
            error("ShatterGlass: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ShatterGlass: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




-- Chain quests whose item arrives on accept (offerings, arena tokens):
-- wait for readiness instead of turning in blind.
local function offeringQuest(id)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= 30000 then
            error("ShatterGlass: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5313) then
        print("ShatterGlass: already complete")
        return
    end

    mapItemQuest(5298, "hedgemaze", { 4678 }, {
        { monster = "Knight's Reflection",
          item = "Knight's Reflection Dispersed", qty = 1 },
    })
    -- The goblin and minotaur hunts pin the placements Skua
    -- uses (HuntMonsterMapID 48 and 20): the maze reuses both
    -- names across its cells.
    mapItemQuest(5299, "hedgemaze", { 4679 }, {
        { monster = "Mirrored Shard", item = "Mirror Shard Slain", qty = 4 },
        { monster = 48, item = "Hedge Goblin Slain", qty = 4 },
        { monster = 20, item = "Minotaur Slain", qty = 3 },
    })
    killQuest(5300, "hedgemaze", {
        { monster = "Knight's Reflection", item = 'Knights "Questioned"', qty = 5 },
    })
    mapItemQuest(5301, "hedgemaze", { 4680 })
    killQuest(5302, "hedgemaze", {
        { monster = "Hedge Goblin", item = "Goblin Torch", qty = 12 },
    })
    mapItemQuest(5303, "hedgemaze", { 4681 })
    killQuest(5304, "hedgemaze", {
        { monster = "Mirrored Shard", item = "Shard of Mirrored Glass", qty = 9 },
    })
    mapItemQuest(5305, "hedgemaze", { 4682 })
    killQuest(5306, "hedgemaze", {
        { monster = "Minotaur Prime", item = "Minotaur Prime Defeated", qty = 1 },
    })
    mapItemQuest(5307, "hedgemaze", { 4683 })
    mapItemQuest(5308, "hedgemaze", { 4684 })
    mapItemQuest(5309, "hedgemaze", { 4685 })
    killQuest(5310, "hedgemaze", {
        { cell = "r21", pad = "Right", item = "Maze Monster Killed", qty = 8 },
    })
    mapItemQuest(5311, "hedgemaze", { 4686 })
    killQuest(5312, "hedgemaze", {
        { monster = "Shattered Knight", item = "Shattered Knight Defeated", qty = 1 },
    })
    killQuest(5313, "hedgemaze", {
        { monster = "Resurrected Minotaur",
          item = "Resurrected Minotaur Prime Defeated", qty = 1 },
    })
    print("ShatterGlass: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
