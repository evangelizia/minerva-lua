--- name: The World
--- keywords: story, elegy of madness, darkon, the world, world

-- The World, ported from CoreAstravia.TheWorld.
-- Quests 8723-8733 in The World, ending at Darkon.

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
        error("TheWorld: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("TheWorld: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("TheWorld: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("TheWorld: " .. tostring(err), 0) end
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
            error("TheWorld: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("TheWorld: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function huntMapId(map, mapId, item, qty)
    bot.travel(map)
    local cell
    for id, row in pairs(engine.placements()) do
        if tonumber(id) == mapId then
            cell = row.cell
            break
        end
    end
    if not cell then
        error("TheWorld: no placement for monster " .. mapId, 0)
    end
    local ok, err = Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false })
    if not ok then
        error("TheWorld: hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

local function run()
    if completedBefore(8733) then
        print("TheWorld: already complete")
        return
    end

    mapItemQuest(8723, "theworld", { 10289 })
    killQuest(8724, "theworld", {
        { monster = "Nothingness", item = "Nothingness Dispelled", qty = 12 },
    })
    killQuest(8725, "theworld", {
        { monster = "Re", item = "Re Defeated", qty = 1 },
    })
    killQuest(8726, "theworld", {
        { monster = "Fa", item = "Fa Defeated", qty = 1 },
    })
    killQuest(8727, "theworld", {
        { monster = "Ti", item = "Ti Defeated", qty = 1 },
    })
    killQuest(8728, "theworld", {
        { monster = "So", item = "So Battled", qty = 1 },
    })
    killQuest(8729, "theworld", {
        { monster = "Nothingness", item = "Nothingness Abated", qty = 10 },
    })
    killQuest(8730, "theworld", {
        { monster = "So", item = "So Defeated", qty = 1 },
    })
    killQuest(8731, "theworld", {
        { monster = "So", item = "So Fully Defeated", qty = 1 },
    })
    killQuest(8732, "theworld", {
        { monster = "Darkon", item = "Darkon Defeated", qty = 1 },
    })

    if not completedBefore(8733) then
        local q = accept(8733)
        if q then
            huntMapId("theworld", 12, "Encore Darkon Defeated", 1)
            turnIn(q)
        end
    end
    print("TheWorld: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
