--- name: Iadoa
--- keywords: story, chaos, iadoa, the span, 13 lords of chaos

-- Iadoa, the ninth Lord of Chaos, ported from Core13LoC.Iadoa.
-- Quests 2239-2519 span The Span, the Time Library, Time Void, AQ/DF/MQ
-- Lessons, Deep Chaos and Time Space.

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
        error("Iadoa: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then return end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Iadoa: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Iadoa: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

-- Send the room's map items until the accepted quest has every turn-in item;
-- several rooms hand out multiple different quest items. Hunts run first.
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
            error("Iadoa: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Iadoa: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(2519) then
        print("Iadoa: already complete")
        return
    end

    mapItemQuest(2239, "thespan", { 1358, 1359, 1360, 1361, 1362, 1363 })

    killQuest(2240, "timelibrary", {
        { monster = "Sneak", item = "AQ Dimension Key", qty = 1 },
        { monster = "Tog", item = "DF Dimension Key", qty = 1 },
        { monster = "Shadowscythe", item = "MQ Dimension Key", qty = 1 },
    })
    mapItemQuest(2241, "timelibrary", { 1365 }, {
        { monster = "Moglin Ghost", item = "Necromancy in AQ Knowledge", qty = 1 },
        { monster = "Undead Knight", item = "Tales of Planet-Peril Page", qty = 6 },
    })
    mapItemQuest(2242, "timelibrary", { 1366 }, {
        { monster = "Tog", item = "Elemental Orb Knowledge", qty = 8 },
        { monster = "Tog", item = '"Draconic Prophecy" Page', qty = 6 },
    })
    mapItemQuest(2243, "timelibrary", { 1367 }, {
        { monster = "Shadowscythe", item = "Shadowscythe Combat Strategy", qty = 7 },
        { monster = "Training Globe", item = "Galactic Hypertron Engines: A Primer", qty = 1 },
    })
    mapItemQuest(2244, "timelibrary", { 1368 }, {
        { monster = "Queen's Recruit", item = "The Future is Now", qty = 3 },
        { monster = "Queen's Recruit", item = "Past Failures Brought Us Here", qty = 2 },
        { monster = "Queen's Knight", item = "Princess Freed... but for what?", qty = 2 },
    })

    killQuest(2253, "timevoid", {
        { monster = "Ephemerite", item = "Ephemeral Dust", qty = 9 },
    })
    mapItemQuest(2254, "timevoid", { 1438 }, {
        { monster = "Time-Travel Fairy", item = "Exaglass", qty = 4 },
        { monster = "Time-Travel Fairy", item = "Fairy Plasma", qty = 8 },
    })
    mapItemQuest(2255, "timevoid", { 1439 }, {
        { monster = "Ephemerite", item = "Ephemeral Dust", qty = 4 },
        { monster = "Time-Travel Fairy", item = "Fairy Plasma", qty = 4 },
    })
    killQuest(2256, "timevoid", {
        { monster = "Time-Travel Fairy", item = "Powdered Fairy Wings", qty = 6 },
        { monster = "Void Phoenix", item = "Dried Phoenix Tears", qty = 6 },
    })
    mapItemQuest(2257, "timevoid", { 1440, 1441, 1442, 1443 })
    killQuest(2258, "timevoid", {
        { monster = "Unending Avatar", item = "Avatar Slain", qty = 1 },
    })

    mapItemQuest(2376, "aqlesson", { 1467 })
    killQuest(2377, "aqlesson", {
        { monster = "Ninja", item = "Obstacle Obliterated", qty = 9 },
    })
    mapItemQuest(2378, "aqlesson", { 1468, 1469 })
    mapItemQuest(2379, "aqlesson", { 1470, 1471 }, {
        { monster = "Eternite Ore", item = "TimeSpark Acquired", qty = 3 },
        { monster = "Water Elemental", item = "Tears of Joy Acquired", qty = 3 },
    })
    mapItemQuest(2380, "aqlesson", { 1473, 1472 }, {
        { monster = "Ice Elemental", item = "Frigid Liquid Acquired", qty = 3 },
        { monster = "Fire Elemental", item = "Heart of Lava Acquired", qty = 3 },
    })
    killQuest(2381, "aqlesson", {
        { monster = "Void Dragon", item = "Void Dragon Slain", qty = 3 },
    })
    killQuest(2382, "aqlesson", {
        { monster = "Firezard", item = "Fire Orb Shard Regained", qty = 6 },
    })
    killQuest(2383, "aqlesson", {
        { monster = "Ice Elemental", item = "Ice Scythe Acquired!", qty = 1 },
    })
    mapItemQuest(2384, "thespan", { 1474 })
    killQuest(2385, "aqlesson", {
        { monster = "Akriloth", item = "Akriloth Slain!", qty = 1 },
    })
    killQuest(2386, "aqlesson", {
        { monster = "Carnax", item = "Carnax Slain!", qty = 1 },
    })

    mapItemQuest(2470, "dflesson", { 1549 })
    killQuest(2471, "dflesson", {
        { monster = "Fire Elemental", item = "Slain Flame Elemental", qty = 8 },
        { monster = "Fire Elemental", item = "Chaos Gemerald", qty = 4 },
    })
    killQuest(2472, "dflesson", {
        { monster = "Lava Slime", item = "Slain Slime", qty = 5 },
        { monster = "Fire Elemental", item = "Slain Elemental", qty = 6 },
        { monster = "Fire Elemental", item = "Blue Clue", qty = 1 },
    })
    killQuest(2473, "dflesson", {
        { monster = "Tog", item = "Life AND the Universe", qty = 4 },
        { monster = "Agitated Orb", item = "Everything", qty = 5 },
        { monster = "Agitated Orb", item = "Hoopy Frood's Towel", qty = 3 },
    })
    killQuest(2474, "dflesson", {
        { monster = "Vultragon", item = "Chaorrupted Dragon Egg", qty = 1 },
    })
    killQuest(2475, "dflesson", {
        { monster = "Chaos Sp-Eye", item = "Blinded Sp-Eyes", qty = 4 },
    })
    killQuest(2476, "dflesson", {
        { monster = "Chaorrupted Evil Soldier", item = "Smashed Skeletons", qty = 8 },
    })
    killQuest(2477, "dflesson", {
        { monster = "Lava Golem", item = "Golem Crushed", qty = 6 },
        { monster = "Fire Elemental", item = "Elemental Eliminated", qty = 3 },
    })
    killQuest(2478, "dflesson", {
        { monster = "Chaotic Horcboar", item = "Hero Protein", qty = 1 },
        { monster = "Chaotic Chicken", item = "Spell Rune", qty = 5 },
    })
    killQuest(2479, "dflesson", {
        { monster = "Fluffy the Dracolich", item = "Fluffy Finished", qty = 1 },
    })

    mapItemQuest(2504, "mqlesson", { 1580 })
    killQuest(2505, "mqlesson", {
        { monster = "Asteroid", item = "Iadoa's Mind Fragments", qty = 3 },
    })
    mapItemQuest(2506, "mqlesson", { 1581 })
    killQuest(2507, "mqlesson", {
        { monster = "MystRaven Student", item = "Shadowscythe Emblem", qty = 8 },
    })
    killQuest(2508, "mqlesson", {
        { monster = "Training Globe", item = "Training Globe Defeated", qty = 10 },
    })
    killQuest(2509, "mqlesson", {
        { monster = "MystRaven Student", item = "Worsh's Motto", qty = 1 },
    })
    killQuest(2510, "mqlesson", {
        { monster = "Chaos Shadowscythe", item = "Lecture Pages", qty = 3 },
    })
    killQuest(2511, "mqlesson", {
        { monster = "Chaos Shadowscythe", item = "Truth Glasses", qty = 1 },
        { monster = "Chaos Shadowscythe", item = "Darkness Destroyed", qty = 13 },
    })
    killQuest(2512, "mqlesson", {
        { monster = "Dragonoid", item = "Dragonoid Defeated", qty = 1 },
    })

    killQuest(2513, "deepchaos", {
        { monster = "Chaotic Merdrac", item = "Spy Slain", qty = 8 },
    })
    killQuest(2515, "deepchaos", {
        { monster = "Chaos Angler", item = "Sanity Lure", qty = 7 },
    })
    mapItemQuest(2516, "deepchaos", { 1582 })
    killQuest(2517, "deepchaos", {
        { monster = "Kathool", item = "Kathool Defeated", qty = 1 },
    })

    killQuest(2518, "timespace", {
        { monster = "Astral Ephemerite", item = "Star Death", qty = 6 },
    })
    killQuest(2519, "timespace", {
        { monster = "Chaos Lord Iadoa", item = "Iadoa Defeated", qty = 1 },
    })
    print("Iadoa: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
