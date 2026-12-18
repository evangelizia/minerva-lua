--- name: Dark Ally
--- keywords: story, shadows of war, dark ally, dage, underfiend

-- Dark Ally, ported from CoreSoW.DarkAlly.
-- Quests 7419-7428 forge gear for Dage's minions and defeat
-- the Underfiend.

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
        error("DarkAlly: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DarkAlly: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DarkAlly: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("DarkAlly: " .. tostring(err), 0) end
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
            error("DarkAlly: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DarkAlly: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end


local function run()
    if completedBefore(7428) then
        print("DarkAlly: already complete")
        return
    end

    mapItemQuest(7419, "darkally", { 7179 }, {
        { cell = "r2", pad = "Left", monster = "Shadow",
          item = "Shadow Destroyed", qty = 10 },
    })
    killQuest(7420, "darkally", {
        { monster = "Underworld Golem", item = "Underworld Granite", qty = 8 },
        { monster = "Underworld Golem", item = "Underworld Diamond", qty = 8 },
    })
    mapItemQuest(7421, "darkally", { 7180, 7181 })
    killQuest(7422, "darkally", {
        { cell = "r2", pad = "Left", monster = "Dark Makai",
          item = "Fresh Soul", qty = 10 },
    })
    killQuest(7423, "darkally", {
        { cell = "r2", pad = "Left", item = "Shredded Shadow", qty = 9 },
    })
    killQuest(7424, "darkally", {
        { monster = "Legion Defector", item = "Defectors Slain", qty = 10 },
        { monster = "Legion Defector", item = "Legion Soul", qty = 5 },
    })
    killQuest(7425, "darkally", {
        { monster = "Frozen Pyromancer", item = "Frozen Fire", qty = 1 },
    })
    killQuest(7426, "darkally", {
        { monster = "Underworld Golem", item = "Infernal Coal", qty = 8 },
    })
    mapItemQuest(7427, "darkally", { 7182 })
    killQuest(7428, "darkally", {
        { monster = "Underfiend", item = "Underfiend Defeated", qty = 1 },
    })
    print("DarkAlly: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
