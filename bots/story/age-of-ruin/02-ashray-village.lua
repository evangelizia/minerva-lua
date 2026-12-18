--- name: Ashray Village
--- keywords: story, age of ruin, ashray village, ashray, seafoam

-- Ashray Village, ported from CoreAOR.AshrayVillage.
-- Quests 9225-9234 deal with the troubles of Ashray Village.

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
        error("AshrayVillage: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("AshrayVillage: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("AshrayVillage: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("AshrayVillage: " .. tostring(err), 0) end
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
            error("AshrayVillage: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("AshrayVillage: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9234) then
        print("AshrayVillage: already complete")
        return
    end

    killQuest(9225, "ashray", {
        { monster = "Kitefin Shark Bait", item = "Bait Caught", qty = 8 },
    })
    mapItemQuest(9226, "ashray", { 11663, 11664 }, {
        { monster = "Ashray Fisherman", item = "Fisherman's Trident", qty = 4 },
    })
    killQuest(9227, "ashray", {
        { monster = "Ghostly Eel", item = "Eeltoplasm", qty = 8 },
    })
    mapItemQuest(9228, "ashray", { 11665 }, {
        { monster = "Stagnant Water", item = "Elemental Cleared", qty = 8 },
    })
    mapItemQuest(9229, "ashray", { 11666 }, {
        { monster = "Ashray Fisherman", item = "Fisherman Repelled", qty = 8 },
    })
    killQuest(9230, "ashray", {
        { monster = "Kitefin Shark Bait", item = "Goopy Shark Meat", qty = 5 },
    })
    mapItemQuest(9231, "ashray", { 11667 }, {
        { monster = "Ghostly Eel", item = "Excorsized Eel", qty = 8 },
    })
    mapItemQuest(9232, "ashray", { 11668 }, {
        { monster = "Stagnant Water", item = "Water Samples", qty = 3 },
    })
    mapItemQuest(9233, "ashray", { 11669, 11670 })
    killQuest(9234, "ashray", {
        { monster = "Seafoam Elemental", item = "Defeat Seafoam Elemental", qty = 1 },
    })
    print("AshrayVillage: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
