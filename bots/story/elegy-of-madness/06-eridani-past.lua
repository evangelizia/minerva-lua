--- name: Eridani Past
--- keywords: story, elegy of madness, darkon, eridani, past

-- Eridani Past, ported from CoreAstravia.EridaniPast.
-- Quests 8521-8530 in Eridani Past.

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
        error("EridaniPast: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("EridaniPast: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("EridaniPast: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("EridaniPast: " .. tostring(err), 0) end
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
            error("EridaniPast: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("EridaniPast: quest " .. id .. " " .. tostring(err), 0)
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
        error("EridaniPast: no placement for monster " .. mapId, 0)
    end
    local ok, err = Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false })
    if not ok then
        error("EridaniPast: hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

local function run()
    if completedBefore(8530) then
        print("EridaniPast: already complete")
        return
    end

    mapItemQuest(8521, "eridanipast", { 9681 })
    killQuest(8522, "eridanipast", {
        { monster = "Bandit", item = "Bandit Defeated", qty = 7 },
        { monster = "Dog", item = "Dog Defeated", qty = 7 },
    })
    mapItemQuest(8523, "eridanipast", { 9676 })
    killQuest(8524, "eridanipast", {
        { monster = "Bandit", item = "Bandit Interrogated", qty = 8 },
    })
    mapItemQuest(8525, "eridanipast", { 9677 }, {
        { monster = "Bat", item = "Bat Swatted", qty = 8 },
    })
    mapItemQuest(8526, "eridanipast", { 9678, 9679 })
    killQuest(8527, "eridanipast", {
        { monster = "Bat", item = "Bat Wings", qty = 8 },
        { monster = "Dog", item = "Dog Released", qty = 8 },
    })
    killQuest(8528, "eridanipast", {
        { monster = "Bandit", item = "Bandit Attire", qty = 8 },
    })

    if not completedBefore(8529) then
        local q = accept(8529)
        if q then
            huntMapId("eridanipast", 18, "Paladin Dueled", 1)
            turnIn(q)
        end
    end

    mapItemQuest(8530, "eridanipast", { 9680 }, {
        { monster = "Bandit", item = "Bandit Remnants", qty = 7 },
    })
    print("EridaniPast: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
