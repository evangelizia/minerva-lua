--- name: Dead Lines
--- keywords: story, shadows of war, dead lines, deadlines, eternal dragon

-- Dead Lines, ported from CoreSoW.DeadLines.
-- Quests 8859-8868 listen to the echoes of the dead lines
-- and face the Eternal Dragon.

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
        error("DeadLines: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DeadLines: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DeadLines: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("DeadLines: " .. tostring(err), 0) end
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
            error("DeadLines: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DeadLines: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(8868) then
        print("DeadLines: already complete")
        return
    end

    mapItemQuest(8859, "deadlines", { 10601 })
    mapItemQuest(8860, "deadlines", { 10602 }, {
        { monster = "Frenzied Mana", item = "Mana Dispelled", qty = 6 },
    })
    mapItemQuest(8861, "deadlines", { 10603, 10604 }, {
        { monster = "Shadowfall Warrior", item = "Shadowfall Helm", qty = 7 },
    })
    mapItemQuest(8862, "deadlines", { 10605, 10606 }, {
        { monster = "Swordhaven Knight", item = "Knight's Crest", qty = 7 },
    })
    mapItemQuest(8863, "deadlines", { 10607, 10608 }, {
        { monster = "Shadowfall Warrior", item = "Shadowfall Bones", qty = 7 },
    })
    mapItemQuest(8864, "deadlines", { 10609, 10610 }, {
        { monster = "Swordhaven Knight", item = "Knight's Armaments", qty = 7 },
    })
    mapItemQuest(8865, "deadlines", { 10611, 10612 }, {
        { monster = "Frenzied Mana", item = "Mana Dissipated", qty = 6 },
    })
    mapItemQuest(8866, "deadlines", { 10613 }, {
        { monster = "Chaos Mage", item = "Mage Hoods", qty = 6 },
    })
    mapItemQuest(8867, "deadlines", { 10614 }, {
        { monster = "Frenzied Mana", item = "Mana Cleared", qty = 6 },
    })
    killQuest(8868, "deadlines", {
        { monster = "Eternal Dragon", item = "Eternal Dragon Slain", qty = 1 },
    })
    print("DeadLines: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
