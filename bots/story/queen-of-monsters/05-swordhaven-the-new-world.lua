--- name: Swordhaven The New World
--- keywords: story, queen of monsters, swordhaven, new world, castleinvasion, giant worm

-- Swordhaven The New World, ported from CoreQOM.SwordhavenTheNewWorld.
-- Quests 5575-5586 run through the invasions into castleinvasion,
-- ending at Lord Balax'el. Fights with the equipped class; Skua's
-- Solo class swaps are not ported.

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
        error("Queen of Monsters: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Queen of Monsters: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Queen of Monsters: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Queen of Monsters: " .. tostring(err), 0) end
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
            error("Queen of Monsters: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Queen of Monsters: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function huntAnyInCell(map, cell, pad, item, qty)
    bot.drop.add(item)
    local ok, err = Shared.huntInCell(map, cell, pad, nil, item, qty)
    if not ok then
        error("Queen of Monsters: hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

-- The Giant Worm drops its defeat item at 100% in one cell; kill whatever
-- stands there and wait for the pickup, as Skua does.
local function wormQuest(id, cell, dropName)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    bot.drop.add(dropName)
    local arrived = bot.travel("castleinvasion", cell, "Left")
    if arrived == false then
        error("Queen of Monsters: quest " .. id .. " could not join castleinvasion "
            .. cell, 0)
    end
    bot.checkpoint()
    local result = bot.kill(function() return true end, { timeout = 120000 })
    bot.drop.pickup({ dropName })
    if result ~= "killed" then bot.wait(500) end
    if not Shared.waitFor(dropName, 1, { timeout = 60000 }) then
        bot.checkpoint(nil)
        error("Queen of Monsters: quest " .. id .. " pickup " .. dropName
            .. " did not arrive", 0)
    end
    bot.checkpoint(nil)
    turnIn(q)
end

local function run()
    if completedBefore(5586) then
        print("Queen of Monsters: Swordhaven The New World already complete")
        return
    end

    completeQuest(5575, "safiriainvasion", {
        { monster = "Fallen Knight", item = "Fallen Knight's Armor", qty = 5,
            cell = "r4", pad = "Left" },
        { monster = "Infernal Knight", item = "Infernal Knight's Armor", qty = 5,
            cell = "r4", pad = "Left" },
    })

    killQuest(5576, "shadowfallinvasion", {
        { monster = "Nethermage", item = "Nethermage Energy", qty = 5 },
    })

    killQuest(5577, "shadowfallinvasion", {
        { monster = "Diabolical Scryer", item = "Scryer's Orb", qty = 4 },
    })

    if not completedBefore(5578) then
        local q = accept(5578)
        if q then
            huntAnyInCell("doompally", "r3", "Right", "Doomwood Invaders Fought", 4)
            huntAnyInCell("darkoviainvasion", "Enter", "Spawn",
                "Darkovia Invaders Fought", 4)
            huntAnyInCell("shadowfallinvasion", "r4", "Left",
                "Shadowfall Invaders Fought", 4)
            turnIn(q)
        end
    end

    mapItemQuest(5579, "castleinvasion", { 5055, 5056 })
    mapItemQuest(5580, "castleinvasion", { 5058 })

    completeQuest(5581, "castleinvasion", {
        { monster = "Infernal Knight", item = "Infernal Knights Slain", qty = 3 },
        { monster = "Fallen Knight", item = "Fallen Knights Slain", qty = 3 },
        { monster = "Nethermage", item = "Nethermages Slain", qty = 3 },
    })

    wormQuest(5582, "r2a", "Giant Worm of Teeth Defeated")

    mapItemQuest(5583, "castleinvasion", { 5057 })

    completeQuest(5584, "castleinvasion", {
        { monster = "Infernal Imp", item = "Infernal Imps Slain", qty = 4 },
        { monster = "Underworld Hound", item = "Underworld Hounds Slain", qty = 4 },
    })

    -- Reload the map for the worm, as Skua does.
    bot.travel("castleinvasion")
    bot.wait(2500)

    wormQuest(5585, "r6a", "Giant Worm of Teeth Defeated... Again!")

    killQuest(5586, "castleinvasion", {
        { monster = "Lord Balax'el", item = "Lord Balax'el Defeated", qty = 1 },
    })

    print("Queen of Monsters: Swordhaven The New World complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
