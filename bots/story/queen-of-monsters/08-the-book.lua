--- name: The Book
--- keywords: story, queen of monsters, book, forestreach, backroom, deepforest, aberration

-- The Book, ported from CoreQOM.TheBook.
-- Quests 8048-8080 run through forestreach and the backroom into
-- the deepforest, ending at the Aberrant Horror. Fights with the
-- equipped class.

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

local function run()
    if completedBefore(8080) then
        print("Queen of Monsters: The Book already complete")
        return
    end

    completeQuest(8048, "forestreach", {
        { monster = "Monstrous Imp", item = "Monstrous Imp Captured", qty = 8 },
        { monster = "Eldritch Parasite", item = "Eldritch Parasite Captured", qty = 8 },
    })

    killQuest(8049, "forestreach", {
        { monster = "Chaos Spitter", item = "Fragrant Leaves", qty = 8 },
    })

    mapItemQuest(8050, "forestreach", { 8362 }, {
        { monster = "Chaos Sp-eye", item = "Chaos Ichor", qty = 6 },
    })
    mapItemQuest(8051, "forestreach", { 8363 }, {
        { monster = "Chaos Spitter", item = "Chaos Spitter Cutting", qty = 7 },
    })

    completeQuest(8052, "forestreach", {
        { monster = "EldritchWing", item = "EldritchWing Captured", qty = 8 },
        { monster = "Chaos Sp-eye", item = "Chaos Sp-Eye Captured", qty = 8 },
    })
    completeQuest(8053, "forestreach", {
        { monster = "Eldritch Parasite", item = "Eldritch Parasite Slain", qty = 8 },
        { monster = "Monstrous Imp", item = "Monstrous Imp Slain", qty = 8 },
    })
    completeQuest(8054, "forestreach", {
        { monster = "Chaos Spitter", item = "Acidic Pollen", qty = 6 },
        { monster = "Chaos Sp-eye", item = "Eye Gunk", qty = 4 },
    })

    mapItemQuest(8055, "forestreach", { 8364 })

    killQuest(8056, "backroom", {
        { monster = "Chaos Rat", item = "Vermin Slain", qty = 12 },
    })

    mapItemQuest(8057, "backroom", { 8365 })

    killQuest(8058, "backroom", {
        { monster = "Chaos Rat", item = "Library Key", qty = 1 },
    })

    mapItemQuest(8059, "backroom", { 8366 })

    killQuest(8060, "backroom", {
        { monster = "Book Wyrm", item = "Book Wyrm Slain", qty = 1 },
    })
    killQuest(8067, "deepforest", {
        { monster = "Creeping Gaze", item = "Monstrous Cornea", qty = 12 },
    })
    killQuest(8068, "deepforest", {
        { monster = "Eldritch Stalker", item = "Monstrous Tongue", qty = 10 },
    })
    killQuest(8069, "deepforest", {
        { monster = "Terrarsite", item = "Monstrous Ichor", qty = 6 },
    })

    mapItemQuest(8070, "deepforest", { 8415 })

    killQuest(8071, "deepforest", {
        { monster = "Deep Truffle", item = "Luminous Gland", qty = 10 },
    })

    mapItemQuest(8072, "deepforest", { 8416 })

    killQuest(8073, "deepforest", {
        { monster = "Creeping Gaze", item = "Elemental Chaos", qty = 12 },
    })
    killQuest(8074, "deepforest", {
        { monster = "Terrarsite", item = "Corrosive Venom", qty = 7 },
    })

    mapItemQuest(8075, "deepforest", { 8418 })

    killQuest(8076, "deepforest", {
        { monster = "Deep Truffle", item = "Monster Slain", qty = 10 },
    })
    killQuest(8077, "deepforest", {
        { monster = "Deep Truffle", item = "Deep Truffle", qty = 8 },
    })
    killQuest(8078, "deepforest", {
        { monster = "Cthulhoid", item = "Cthulhoids Bribed", qty = 5 },
    })

    mapItemQuest(8079, "deepforest", { 8419, 8420 })

    killQuest(8080, "deepforest", {
        { monster = "Aberrant Horror", item = "Aberrant Horror Slain", qty = 1 },
    })

    print("Queen of Monsters: The Book complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
