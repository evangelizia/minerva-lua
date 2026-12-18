--- name: WarWick Forest
--- keywords: story, age of ruin, warwick forest, warwickforest, kolr, flame of rubedo

-- WarWick Forest, ported from CoreAOR.WarWickForest.
-- Quests 10678-10687 run in warwickforest, ending at Kolr.
-- Fights with the equipped class; Skua's Solo class swaps are
-- not ported.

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
        error("WarWickForest: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("WarWickForest: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("WarWickForest: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("WarWickForest: " .. tostring(err), 0) end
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
            error("WarWickForest: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("WarWickForest: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(10687) then
        print("WarWickForest: already complete")
        return
    end

    mapItemQuest(10678, "warwickforest", { 15656 }, {
        { monster = "Black Phoenix", item = "Black Feathers", qty = 80 },
    })
    mapItemQuest(10679, "warwickforest", { 15657 }, {
        { monster = "Rubedo Elemental", item = "Rubedo Crystal", qty = 6 },
    })

    killQuest(10680, "warwickforest", {
        { monster = "Charred Remnant", item = "Pumice Remnant", qty = 12 },
    })

    mapItemQuest(10681, "warwickforest", { 15658 }, {
        { monster = "Rubedo Elemental", item = "Rubedo Minium", qty = 1 },
    })
    mapItemQuest(10682, "warwickforest", { 15659 }, {
        { item = "Smoldering Ashes", qty = 6, cell = "r8", pad = "Left" },
    })
    mapItemQuest(10683, "warwickforest", { 15660 }, {
        { monster = "Rubedo Match", item = "Rubedo Wing", qty = 18 },
    })
    mapItemQuest(10684, "warwickforest", { 15661 }, {
        { item = "Philosopher's Eye", qty = 15, cell = "r2", pad = "Left" },
    })

    mapItemQuest(10685, "warwickforest", { 15662 })

    killQuest(10686, "warwickforest", {
        { monster = "Idea of a Champion", item = "Idea of a Champion Defeated", qty = 1 },
    })
    killQuest(10687, "warwickforest", {
        { monster = "Flame of Rubedo", item = "Flame of Rubedo Defeated", qty = 1 },
    })

    print("WarWickForest: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
