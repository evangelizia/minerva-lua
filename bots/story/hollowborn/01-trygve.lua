--- name: Trygve
--- keywords: story, hollowborn, hollowborn saga, trygve, vindicator, gramiel

-- Trygve, ported from CoreHollowbornStory.Trygve. Quests 8289-8298
-- in trygve, ending at Gramiel. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "Trygve"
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
    if completedBefore(8298) then
        print(LABEL .. ": already complete")
        return true
    end

    killQuest(8289, "trygve", "Vindicator Recruit")
    mapItemQuest(8290, "trygve", { 9036 }, {
        { monster = "Blood Eagle", item = "Blood Eagle Feather", qty = 9 },
    })
    mapItemQuest(8291, "trygve", { 9037 }, {
        { monster = "Vindicator Recruit", item = "Armor Chunk", qty = 9 },
    })
    mapItemQuest(8292, "trygve", { 9038 }, {
        { monster = "Rune Boar", item = "Patch of Boar Hide", qty = 8 },
    })
    mapItemQuest(8293, "trygve", { 9039 }, {
        { monster = "Vindicator Recruit", item = "Soldiers Pacified", qty = 9 },
    })
    mapItemQuest(8294, "trygve", { 9040 })
    huntQuest(8295, "trygve", {
        { monster = "Blood Eagle", item = "Eagle Talon", qty = 9 },
        { monster = "Rune Boar", item = "Boar Bone", qty = 9 },
    })
    killQuest(8296, "trygve", "Vindicator Recruit")
    huntQuest(8297, "trygve", {
        { monster = "Blood Eagle", item = "Creature Bones", qty = 7 },
        { monster = "Vindicator Recruit", item = "Vindicator Defeated", qty = 7 },
    })
    killQuest(8298, "trygve", "Gramiel")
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
