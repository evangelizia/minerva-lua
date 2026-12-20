--- name: Phoenixrise
--- keywords: story, fire island, phoenixrise, cinderclaw, rescue run

-- Phoenixrise, ported from CoreFireIsland.Phoenixrise. Quests
-- 4201-4213 in phoenixrise, after Feverfew. The 4209 hunt has
-- no Leather Wing step: the wiki turn-in list for Clear out
-- the Caverns is Goblin Claws, Lava Troll Disarmed, Tiger
-- Fang and Ursus Shard only.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Feverfew = require("bots.story.fire-island.03-feverfew")

local LABEL = "Phoenixrise"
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

local function huntQuest(id, map, steps)
    completeQuest(id, map, steps)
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
    if completedBefore(4213) then
        print(LABEL .. ": already complete")
        return true
    end

    Feverfew.main()

    huntQuest(4201, "phoenixrise", {
        { monster = "Lava Troll", item = "Lava Tonic", qty = 5 },
        { monster = "Infernal Goblin", item = "Leather Wing", qty = 3 },
    })
    huntQuest(4202, "phoenixrise", {
        { monster = "Infernal Goblin", item = "Infernal Goblin Slain", qty = 3 },
        { monster = "Lava Troll", item = "Lava Troll Slain", qty = 3 },
        { monster = "Gargrowl", item = "Gargrowl Slain", qty = 3 },
    })
    mapItemQuest(4203, "phoenixrise", { 3283 })
    huntQuest(4204, "phoenixrise", {
        { monster = "Lava Troll", item = "MeltRite Glue", qty = 1 },
        { monster = "Firestorm Tiger", item = "Whole Tigerskin", qty = 2 },
        { monster = "Infernal Goblin", item = "Binding Leather", qty = 3 },
    })
    mapItemQuest(4205, "phoenixrise", { 3285 })
    mapItemQuest(4206, "phoenixrise", { 3282 })
    killQuest(4207, "phoenixrise", "Pyrric Ursus")
    mapItemQuest(4208, "phoenixrise", { 3284 }, {
        { monster = "Infernal Goblin", item = "Infernal Goblin Slain", qty = 6 },
    })
    huntQuest(4209, "phoenixrise", {
        { monster = "Infernal Goblin", item = "Goblin Claws", qty = 5 },
        { monster = "Lava Troll", item = "Lava Troll Disarmed", qty = 3 },
        { monster = "Firestorm Tiger", item = "Tiger Fang", qty = 4 },
        { monster = "Pyrric Ursus", item = "Ursus Shard", qty = 2 },
    })
    huntQuest(4210, "phoenixrise", {
        { monster = "Lava Troll", item = "Sacred Flame", qty = 1 },
        { monster = "Infernal Goblin", item = "Lava Rune", qty = 3 },
        { monster = "Firestorm Tiger", item = "Tiger Claw", qty = 4 },
        { monster = "Pyrric Ursus", item = "Pyrric Gem", qty = 2 },
    })
    killQuest(4211, "phoenixrise", "Lava Troll")
    killQuest(4212, "phoenixrise", "Gargrowl")
    killQuest(4213, "phoenixrise", "Cinderclaw")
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
