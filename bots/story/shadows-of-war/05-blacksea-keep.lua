--- name: Blacksea Keep
--- keywords: story, shadows of war, blacksea keep, bloodbone, teja

-- Blacksea Keep, ported from CoreSoW.BlackseaKeep.
-- Quests 6886-6896 steal through Blacksea Keep for Teja's eye.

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
        error("BlackseaKeep: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("BlackseaKeep: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("BlackseaKeep: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("BlackseaKeep: " .. tostring(err), 0) end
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
            error("BlackseaKeep: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("BlackseaKeep: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(6896) then
        print("BlackseaKeep: already complete")
        return
    end

    killQuest(6886, "blackseakeep", {
        { monster = "Blacksea Scallywag", item = "Booty Key", qty = 6 },
    })
    mapItemQuest(6887, "blackseakeep", { 6446 }, {
        { monster = "Pure Darkness", item = "Shadow Slain", qty = 6 },
    })
    killQuest(6888, "blackseakeep", {
        { monster = "Blacksea Privateer", item = "Privateer Interrogated", qty = 8 },
    })
    killQuest(6889, "blackseakeep", {
        { monster = "Blacksea Scallywag", item = "Set of Lockpicks", qty = 1 },
    })
    mapItemQuest(6890, "blackseakeep", { 6448 })
    killQuest(6891, "blackseakeep", {
        { monster = "Blacksea Privateer", item = "Booty Kicked", qty = 10 },
    })
    killQuest(6892, "blackseakeep", {
        { monster = "BlackSea Pirate Mage", item = "Spell Reagents", qty = 8 },
        { monster = "BlackSea Pirate Mage", item = "Compliant Mage", qty = 1 },
    })
    mapItemQuest(6893, "blackseakeep", { 6449 })
    killQuest(6894, "blackseakeep", {
        { monster = "Blacksea Privateer", item = "Glob o' Pitch", qty = 8 },
    })
    mapItemQuest(6895, "blackseakeep", { 6450 })
    killQuest(6896, "blackseakeep", {
        { monster = "First Mate Bloodbone", item = "Teja's Eye", qty = 1 },
    })
    print("BlackseaKeep: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
