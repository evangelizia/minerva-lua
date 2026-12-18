--- name: Crux Ship
--- keywords: story, crux ship, cruxship, apephryx, mogloween

-- Crux Ship, ported from Story/CruxShip.cs. Quests
-- 4598-4614 (chain slot 97) in the Crux Ship, ending at
-- Apephryx. The Act quests (4600, 4605, 4612, 4614)
-- autocomplete when their cutscene cell is entered, and
-- 4601/4602 turn in from the defend-the-ship cells, as
-- Skua does. The 4616 badge quest (100 Mummy Massacre) is
-- not ported; StoryLine runs with badge = false there.
-- Fights with the equipped class; Skua's Farm/Solo swaps
-- are not ported.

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
        error("CruxShip: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("CruxShip: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("CruxShip: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("CruxShip: " .. tostring(err), 0) end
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
            error("CruxShip: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("CruxShip: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function waitComplete(id)
    local q = bot.quest(id)
    local spent = 0
    while not q.isCompleted() do
        if spent >= 30000 then
            error("CruxShip: quest " .. id .. " did not complete after "
                .. "entering its cutscene cell", 0)
        end
        spent = spent + bot.wait(250)
    end
end

-- Act quests autocompleted by entering their cutscene cell.
local function actQuest(id, cell)
    if completedBefore(id) then return end
    accept(id)
    bot.travel("cruxship", cell, "Left")
    waitComplete(id)
end

local function run()
    if completedBefore(4614) then
        print("CruxShip: already complete")
        return
    end

    killQuest(4598, "cruxship", {
        { cell = "r2", pad = "Left", monster = "Shadow Locust",
          item = "Locusts Defeated", qty = 10 },
    })
    mapItemQuest(4599, "cruxship", { 3901 }, {
        { cell = "r2", pad = "Left", monster = "Shadow Locust",
          item = "Locusts Defeated", qty = 5 },
    })

    actQuest(4600, "Cut1")
    bot.travel("cruxship", "Enter", "Spawn")

    if not bot.quest(4603).isUnlocked() then
        local defend = accept(4601)
        local act2 = accept(4602)
        bot.travel("cruxship", "r5", "Left")
        bot.wait(1500)
        if defend then turnIn(defend) end
        bot.travel("cruxship", "Cut2", "Left")
        bot.wait(1500)
        if act2 then turnIn(act2) end
        bot.travel("cruxship", "r6", "Left")
    end

    killQuest(4603, "cruxship", {
        { monster = "Treasure Hunter", item = "Treasure Hunter Defeated",
          qty = 13 },
    })
    mapItemQuest(4604, "cruxship", { 3902 })

    actQuest(4605, "Cut3")
    bot.travel("cruxship", "Enter", "Spawn")

    killQuest(4606, "cruxship", {
        { monster = "Shadow Locust", item = "Locusts Beaten", qty = 12 },
    })
    killQuest(4607, "cruxship", {
        { monster = "Nokris Plaguebringer",
          item = "Nokris Plaguebringer Defeated", qty = 1 },
        { cell = "r2", pad = "Left", monster = "Shadow Locust",
          item = "Locusts Defeated", qty = 3 },
    })
    killQuest(4610, "cruxship", {
        { monster = "Ancient Mummy", item = "Mummy Defeated", qty = 12 },
        { monster = "Treasure Hunter", item = "Treasure Hunter Defeated",
          qty = 8 },
    })
    killQuest(4611, "cruxship", {
        { monster = "Treasure Hunter Captain", item = "Captain Defeated",
          qty = 1 },
        { monster = "Treasure Hunter", item = "Treasure Hunter Defeated",
          qty = 8 },
    })

    actQuest(4612, "Cut4")

    killQuest(4613, "cruxship", {
        { monster = "Apephryx", item = "Apephryx Defeated", qty = 1 },
    })

    actQuest(4614, "Cut5")
    print("CruxShip: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
