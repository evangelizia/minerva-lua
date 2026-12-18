--- name: Khasaanda
--- keywords: story, chaos, khasaanda, horc, 13 lords of chaos

-- Khasaanda, the eighth Lord of Chaos, ported from Core13LoC.KhasaandaHorc.
-- Quests 1232-1473 follow the Horc side of the Bloodtusk storyline through
-- Ravine Temple, the Alliance, Ancient Temple, Ore Cavern and the Dream Nexus.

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
        error("Khasaanda: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q, wait_rewards)
    if not q then return end
    local ok, err = Shared.turnIn(q,
        { wait_rewards = wait_rewards, register_rewards = true })
    if not ok then
        error("Khasaanda: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Khasaanda: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function chainQuest(id)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    turnIn(q)
end

-- The room gives several distinct quest items, so send its map items until
-- the accepted quest has every turn-in item; hunts for that quest run first.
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

local function questSteps(id, steps)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, step in ipairs(steps) do
        if step.collect then
            local ok, err = collectForQuest(q, step.map, step.collect)
            if not ok then
                error("Khasaanda: quest " .. id .. " " .. tostring(err), 0)
            end
        else
            local ok, err = Shared.huntItem(step.map, step)
            if not ok then
                error("Khasaanda: quest " .. id .. " hunt " .. tostring(step.item)
                    .. " failed: " .. tostring(err), 0)
            end
        end
    end
    turnIn(q)
end

local function mapQuest(id, map, sends)
    questSteps(id, { { map = map, collect = sends } })
end

local function run()
    if completedBefore(1473) then
        print("Khasaanda: already complete")
        return
    end

    questSteps(1232, {
        { map = "crossroads", monster = "Chinchilizard", item = "Scaly Skin Scrub", qty = 7 },
        { map = "bloodtusk", monster = "Trollola Plant", item = "Perfumed Trollola Flower",
            qty = 5 },
        { map = "bloodtusk", collect = { 523 } },
    })
    killQuest(1233, "crossroads", {
        { monster = "Lemurphant", item = "Lemurphant Stones", qty = 5 },
        { monster = "Koalion", item = "Golden Down-Fur", qty = 5 },
    })
    questSteps(1234, {
        { map = "bloodtusk", cell = "r8", pad = "Left", monster = "Crystal-Rock",
            item = "Polished Rocks", qty = 3 },
        { map = "crossroads", monster = "Lemurphant", item = "Lemurphant Ivory", qty = 5 },
        { map = "crossroads", monster = "Chinchilizard", item = "Liz-Leather Thongs", qty = 5 },
        { map = "crossroads", collect = { 525 } },
    })
    questSteps(1235, {
        { map = "bloodtusk", monster = "Trollola Plant", item = "Trollola Plant Resin",
            qty = 4 },
        { map = "crossroads", monster = "Lemurphant", item = "Lemurphant Musk", qty = 5 },
        { map = "crossroads", monster = "Koalion", item = "Fur for Firestarting", qty = 5 },
        { map = "crossroads", collect = { 521 } },
    })
    chainQuest(1236)
    questSteps(1237, {
        { map = "bloodtusk", monster = "Rock", item = "Skin of the Mountain", qty = 3 },
        { map = "crossroads", monster = "Koalion", item = "Koalion Claw", qty = 5 },
        { map = "crossroads", monster = "Lemurphant", item = "Lemurphant Tusks", qty = 5 },
        { map = "crossroads", collect = { 524, 522 } },
    })
    chainQuest(1241)
    chainQuest(1273)

    mapQuest(1280, "ravinetemple", { 553 })
    mapQuest(1281, "ravinetemple", { 554, 555, 556 })
    killQuest(1282, "ravinetemple", {
        { monster = "Temple Guardian", item = "Monster Memory", qty = 10 },
    })
    questSteps(1283, {
        { map = "ravinetemple", monster = "Temple Guardian",
            item = "Sharpened Bone Stake", qty = 5 },
        { map = "ravinetemple", collect = { 557 } },
    })
    killQuest(1284, "ravinetemple", {
        { monster = "Temple Guardian", item = "Weapons Manufacturing Material", qty = 6 },
    })

    mapQuest(1375, "alliance", { 679, 680 })
    killQuest(1376, "alliance", {
        { monster = "Good Soldier", item = "Good Soldier Vanquished", qty = 10 },
        { monster = "Evil Soldier", item = "Evil Soldier Vanquished", qty = 10 },
    })
    mapQuest(1377, "alliance", { 675 })
    mapQuest(1378, "alliance", { 676 })
    killQuest(1379, "alliance", {
        { monster = "Chaorrupted Evil Soldier",
            item = "Chaorrupted Alliance Soldier Slain", qty = 15 },
    })
    killQuest(1380, "alliance", {
        { monster = "General Cynari", item = "Cynari Defeated!", qty = 1 },
        { monster = "General Tibias", item = "Tibias Defeated!", qty = 1 },
    })

    killQuest(1424, "ancienttemple", {
        { monster = "Chaotic Vulture", item = "Chaorruption Cleansed!", qty = 12 },
    })
    questSteps(1425, {
        { map = "ancienttemple", monster = "Chaotic Vulture", item = "Stolen Urn", qty = 7 },
        { map = "ancienttemple", collect = { 706 } },
    })
    killQuest(1426, "ancienttemple", {
        { monster = "Chaos Troll Spirit", item = "Spirit Cleansed", qty = 12 },
    })
    killQuest(1427, "ancienttemple", {
        { monster = "Serpentress", item = "Vial of Venom", qty = 5 },
    })
    mapQuest(1428, "ancienttemple", { 707 })

    mapQuest(1456, "orecavern", { 717 })
    questSteps(1457, {
        { map = "orecavern", monster = "Crashroom", item = "Light Orb Recovered", qty = 10 },
        { map = "orecavern", collect = { 719 } },
    })
    mapQuest(1458, "orecavern", { 718 })
    killQuest(1459, "orecavern", {
        { monster = "Chaorrupted Evil Soldier", item = "Soldier Incapacitated", qty = 14 },
    })
    killQuest(1460, "orecavern", {
        { monster = "Naga Baas", item = "Naga Baas Defeated!", qty = 1 },
    })

    mapQuest(1469, "dreamnexus", { 734, 735, 736, 737 })
    killQuest(1470, "dreamnexus", {
        { monster = "Dark Wyvern", item = "Wyvern Scales", qty = 2 },
        { monster = "Dark Wyvern", item = "Wyvern Claws", qty = 2 },
        { monster = "Aether Serpent", item = "Serpent Fangs", qty = 2 },
        { monster = "Aether Serpent", item = "Serpent Hair", qty = 2 },
    })
    mapQuest(1471, "dreamnexus", { 738, 739 })
    killQuest(1472, "dreamnexus", {
        { monster = "Solar Phoenix", item = "Phoenix Tear", qty = 10 },
        { monster = "Solar Phoenix", item = "Phoenix Blood", qty = 5 },
    })
    killQuest(1473, "dreamnexus", {
        { cell = "r17a", pad = "Up", monster = "Khasaanda", item = "Khasaanda Defeated!",
            qty = 1 },
    })
    print("Khasaanda: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
