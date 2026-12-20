--- name: Pyrewatch
--- keywords: story, fire island, pyrewatch, flee the flames, spreading like wildfire

-- Pyrewatch, ported from CoreFireIsland.Pyrewatch. Quests
-- 4070-4081 in pyrewatch, after Embersea. Single-monster kill
-- quests read their turn-in items from the quest definition
-- at runtime, the way Skua's KillQuest does.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Embersea = require("bots.story.fire-island.01-embersea")

local LABEL = "Pyrewatch"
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
    if completedBefore(4081) then
        print(LABEL .. ": already complete")
        return true
    end

    Embersea.main()

    huntQuest(4070, "pyrewatch", {
        { monster = "Lavazard", item = "Lavazard Slain", qty = 3 },
        { monster = "Fyreborn Tiger", item = "Tiger Slain", qty = 5 },
        { monster = "Caustocrush", item = "Caustocrush Slain", qty = 3 },
    })
    killQuest(4071, "pyrewatch", "Fire Pikeman")
    mapItemQuest(4072, "pyrewatch", { 3159 })
    huntQuest(4073, "pyrewatch", {
        { monster = "Firestorm Knight", item = "Battle Plans", qty = 1 },
        { monster = "Firestorm Knight", item = "Peak Defended", qty = 10 },
    })
    huntQuest(4074, "pyrewatch", {
        { monster = "Fire Pikeman", item = "Pikeman Slain", qty = 3 },
        { monster = "Fire Pikeman", item = "Firestorm Helm", qty = 6 },
        { monster = "Flame Soldier", item = "Flame Soldier Slain", qty = 3 },
        { monster = "Caustocrush", item = "Caustocrush Slain", qty = 3 },
    })
    mapItemQuest(4075, "pyrewatch", { 3160 }, {
        { monster = "Lavazard", item = "Glowing Embers", qty = 5 },
    })
    huntQuest(4076, "pyrewatch", {
        { monster = "Lavazard", item = "Kindling", qty = 3 },
        { monster = "Caustocrush", item = "Flint and Steel", qty = 1 },
        { monster = "Coal Creeper", item = "Coal", qty = 6 },
    })
    mapItemQuest(4077, "pyrewatch", { 3161 }, {
        { monster = "Lavazard", item = "Wickskin Root", qty = 3 },
        { monster = "Lavazard", item = "Zard Marrow", qty = 3 },
        { monster = "Living Lava", item = "Living Lava Blood", qty = 2 },
    })
    killQuest(4078, "pyrewatch", "Storm Scout")
    huntQuest(4079, "pyrewatch", {
        { monster = "Storm Scout", item = "Polish", qty = 1 },
        { monster = "Flame Soldier", item = "Cloth", qty = 1 },
        { monster = "Flame Soldier", item = "Stand Legs", qty = 8 },
        { monster = "Fyreborn Tiger", item = "Reflectors", qty = 4 },
    })
    mapItemQuest(4080, "pyrewatch", { 3162 })
    killQuest(4081, "pyrewatch", "Storm Scout")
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
