--- name: Neo Tower
--- keywords: story, hollowborn, hollowborn saga, neo tower, neotower, vindicator, gramiel

-- Neo Tower, ported from CoreHollowbornStory.NeoTower. Quests 9855-9864
-- in neotower, after Neo Fortress. Fights with the equipped class;
-- Skua's Solo class swaps are not ported, so bring a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local NeoFortress = require("bots.story.hollowborn.02-neo-fortress")

local LABEL = "NeoTower"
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

local function huntQuest(id, map, steps)
    completeQuest(id, map, steps)
end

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
        local ok, err = Shared.huntItem(map, need, { quest = q })
        if not ok then
            error(LABEL .. ": quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error(LABEL .. ": quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(9864) then
        print(LABEL .. ": already complete")
        return true
    end

    NeoFortress.main()

    killQuest(9855, "neotower", "Dawn Vindicator Soldier")
    killQuest(9856, "neotower", "Vindicator Beast")
    killQuest(9857, "neotower", "Vindicator Draconian")
    mapItemQuest(9858, "neotower", { 13581 }, {
        { monster = "Vindicator Draconian", item = "Tower Key", qty = 1 },
    })
    killQuest(9859, "neotower", "Vindicator Assassin")
    killQuest(9860, "neotower", "Vindicator BeastTamer")
    killQuest(9861, "neotower", "Vindicator Beast")
    killQuest(9862, "neotower", "Dawn Vindicator Soldier")
    huntQuest(9863, "neotower", {
        { monster = "Dawn Vindicator Soldier", item = "Soldier's Grace", qty = 8 },
        { monster = "Vindicator Beast", item = "Beast's Grace", qty = 8 },
    })
    killQuest(9864, "neotower", "Vindicator Priest")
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
