--- name: Neo Fortress
--- keywords: story, hollowborn, hollowborn saga, neo fortress, neofortress, vindicator

-- Neo Fortress, ported from CoreHollowbornStory.NeoFortress. Quests
-- 9281-9290 in neofortress, after Trygve. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Trygve = require("bots.story.hollowborn.01-trygve")

local LABEL = "NeoFortress"
local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error(LABEL .. ": quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error(LABEL .. ": turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error(LABEL .. ": quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
end

-- A single-monster kill quest: the drop comes from the quest's turn-in
-- definition instead of a hardcoded item name.
local function killQuest(id, map, monster)
    local quest = bot.quest(id)
    local known, why = quest.ensureKnown()
    if not known then
        error(LABEL .. ": quest " .. id .. " did not load: " .. tostring(why), 0)
    end
    local data = quest.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        error(LABEL .. ": quest " .. id .. " has no turn-in requirements", 0)
    end
    local steps = {}
    for _, need in ipairs(needs) do
        steps[#steps + 1] = {
            monster = monster,
            item = need.item,
            qty = need.qty or 1,
        }
    end
    completeQuest(id, map, steps)
end

-- Send the room's map items until the accepted quest has every turn-in item;
-- map rooms hand out several quest items or changed counts.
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

local function mapItemQuest(id, map, sends)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error(LABEL .. ": quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(9290) then
        print(LABEL .. ": already complete")
        return true
    end

    Trygve.main()

    mapItemQuest(9281, "neofortress", { 11806 })
    killQuest(9282, "neofortress", "Vindicator Recruit")
    killQuest(9283, "neofortress", "Vindicator Hound")
    killQuest(9284, "neofortress", "Vindicator Beast")
    killQuest(9285, "neofortress", "Vindicator Soldier")
    mapItemQuest(9286, "neofortress", { 11807 })
    killQuest(9287, "neofortress", "Vindicator General")
    killQuest(9288, "neofortress", "Vindicator Recruit")
    killQuest(9289, "neofortress", "Vindicator General")
    mapItemQuest(9290, "neofortress", { 11808 })
    print(LABEL .. ": complete")
    return true
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
