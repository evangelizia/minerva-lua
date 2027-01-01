--- name: Khasaanda (Troll)
--- keywords: story, chaos, khasaanda, troll, bloodtusk, 13 lords of chaos

-- Khasaanda, the eighth Lord of Chaos, Troll side, ported from
-- Core13LoC.KhasaandaTroll (Story/LordsofChaos/09Khasaanda(Troll).cs).
-- Quests 1226-1468 follow the Troll side of the Bloodtusk storyline
-- through Ravine Crossroads, Bloodtusk Ravine, Ravine Temple, the
-- Alliance, Ancient Temple, Ore Cavern and the Dream Nexus. The Horc
-- side is bots/story/chaos-lords/08-khasaanda (slot 52); this is the
-- parallel slot 51 chain.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "Khasaanda (Troll)"
local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error(LABEL .. ": quest " .. id .. " did not accept: "
            .. tostring(err), 0)
    end
    return q
end

local function turnIn(q, wait_rewards)
    if not q then return end
    local ok, err = Shared.turnIn(q,
        { wait_rewards = wait_rewards, register_rewards = true })
    if not ok then
        error(LABEL .. ": quest " .. q.id .. " turn-in failed: "
            .. tostring(err), 0)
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
        return false, "could not join " .. tostring(map) .. ": "
            .. tostring(joinErr)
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
                error(LABEL .. ": quest " .. id .. " " .. tostring(err), 0)
            end
        else
            local ok, err = Shared.huntItem(step.map, step)
            if not ok then
                error(LABEL .. ": quest " .. id .. " hunt " .. tostring(step.item)
                    .. " failed: " .. tostring(err), 0)
            end
        end
    end
    turnIn(q)
end

local function mapQuest(id, map, sends)
    questSteps(id, { { map = map, collect = sends } })
end

-- Eclipse (1240): the cutscene opens in crossroads CutE before the quest
-- can be turned in.
local function eclipseCutscene()
    if completedBefore(1240) then return end
    local q = accept(1240)
    if not q then return end
    if bot.travel("crossroads") == false then
        error(LABEL .. ": could not join crossroads", 0)
    end
    bot.wait(2000)
    if bot.travel("crossroads") == false then
        error(LABEL .. ": could not join crossroads", 0)
    end
    if bot.travel("crossroads", "CutE", "Left") == false then
        error(LABEL .. ": could not reach crossroads CutE", 0)
    end
    bot.wait(2000)
    if not q.isCompleted() then
        local ok, err = Shared.turnIn(q,
            { wait_rewards = true, register_rewards = true })
        if not ok then
            error(LABEL .. ": quest 1240 turn-in failed: " .. tostring(err), 0)
        end
    end
end

local function run()
    if completedBefore(1468) then
        print(LABEL .. ": already complete")
        return
    end

    questSteps(1226, {
        { map = "crossroads", monster = "Chinchilizard",
            item = "Scaly Skin Scrub", qty = 7 },
        { map = "bloodtusk", monster = "Trollola Plant",
            item = "Perfumed Trollola Flower", qty = 5 },
        { map = "bloodtusk", collect = { 523 } },
    })
    killQuest(1227, "crossroads", {
        { monster = "Lemurphant", item = "Lemurphant Stones", qty = 5 },
        { monster = "Koalion", item = "Golden Down-Fur", qty = 5 },
    })
    questSteps(1228, {
        { map = "bloodtusk", monster = "Crystal-Rock",
            item = "Mountain Crystal", qty = 3 },
        { map = "crossroads", monster = "Chinchilizard",
            item = "Liz-Leather Thongs", qty = 5 },
        { map = "crossroads", monster = "Lemurphant",
            item = "Lemurphant Ivory", qty = 5 },
        { map = "crossroads", collect = { 525 } },
    })
    questSteps(1229, {
        { map = "crossroads", monster = "Lemurphant",
            item = "Lemurphant Musk", qty = 5 },
        { map = "bloodtusk", monster = "Trollola Plant",
            item = "Trollola Plant Resin", qty = 4 },
        { map = "crossroads", monster = "Koalion",
            item = "Fur for Firestarting", qty = 5 },
        { map = "crossroads", collect = { 521 } },
    })
    chainQuest(1230)
    questSteps(1231, {
        { map = "crossroads", monster = "Lemurphant",
            item = "Lemurphant Tusks", qty = 5 },
        { map = "crossroads", monster = "Koalion",
            item = "Koalion Claw", qty = 5 },
        { map = "bloodtusk", monster = "Crystal-Rock",
            item = "Singing Crystals", qty = 3 },
        { map = "crossroads", collect = { 522, 524 } },
    })
    eclipseCutscene()
    chainQuest(1272)

    mapQuest(1274, "ravinetemple", { 553 })
    mapQuest(1275, "ravinetemple", { 554, 555, 556 })
    killQuest(1276, "ravinetemple", {
        { monster = "Temple Guardian", item = "Monster Memory", qty = 10 },
    })
    questSteps(1277, {
        { map = "ravinetemple", monster = "Temple Guardian",
            item = "Sharpened Bone Stake", qty = 5 },
        { map = "ravinetemple", collect = { 557 } },
    })
    killQuest(1278, "ravinetemple", {
        { monster = "Temple Guardian",
            item = "Weapons Manufacturing Material", qty = 6 },
    })

    mapQuest(1369, "alliance", { 679, 680 })
    killQuest(1370, "alliance", {
        { monster = "Good Soldier", item = "Good Soldier Vanquished", qty = 6 },
        { monster = "Evil Soldier", item = "Evil Soldier Vanquished", qty = 6 },
    })
    mapQuest(1371, "alliance", { 675 })
    mapQuest(1372, "alliance", { 676 })
    killQuest(1373, "alliance", {
        { monster = "Chaorrupted Evil Soldier",
            item = "Chaorrupted Alliance Soldier Slain", qty = 15 },
    })
    killQuest(1374, "alliance", {
        { monster = "General Cynari", item = "Cynari Defeated!", qty = 1 },
        { monster = "General Tibias", item = "Tibias Defeated!", qty = 1 },
    })

    killQuest(1419, "ancienttemple", {
        { monster = "Chaotic Vulture", item = "Chaorruption Cleansed!",
            qty = 12 },
    })
    questSteps(1420, {
        { map = "ancienttemple", monster = "Chaotic Vulture",
            item = "Stolen Urn", qty = 7 },
        { map = "ancienttemple", collect = { 706 } },
    })
    killQuest(1421, "ancienttemple", {
        { monster = "Chaos Troll Spirit", item = "Spirit Cleansed", qty = 12 },
    })
    killQuest(1422, "ancienttemple", {
        { monster = "Serpentress", item = "Vial of Venom", qty = 5 },
    })
    mapQuest(1423, "ancienttemple", { 707 })

    mapQuest(1451, "orecavern", { 717 })
    questSteps(1452, {
        { map = "orecavern", monster = "Crashroom",
            item = "Light Orb Recovered", qty = 10 },
        { map = "orecavern", collect = { 719 } },
    })
    mapQuest(1453, "orecavern", { 718 })
    killQuest(1454, "orecavern", {
        { monster = "Chaorrupted Evil Soldier", item = "Soldier Incapacitated",
            qty = 14 },
    })
    killQuest(1455, "orecavern", {
        { monster = "Naga Baas", item = "Naga Baas Defeated!", qty = 1 },
    })

    mapQuest(1464, "dreamnexus", { 734, 735, 736, 737 })
    killQuest(1465, "dreamnexus", {
        { monster = "Dark Wyvern", item = "Wyvern Scales", qty = 2 },
        { monster = "Dark Wyvern", item = "Wyvern Claws", qty = 2 },
        { monster = "Aether Serpent", item = "Serpent Fangs", qty = 2 },
        { monster = "Aether Serpent", item = "Serpent Hair", qty = 2 },
    })
    mapQuest(1466, "dreamnexus", { 738, 739 })
    killQuest(1467, "dreamnexus", {
        { monster = "Solar Phoenix", item = "Phoenix Tear", qty = 10 },
        { monster = "Solar Phoenix", item = "Phoenix Blood", qty = 5 },
    })
    killQuest(1468, "dreamnexus", {
        { cell = "r17a", pad = "Up", monster = "Khasaanda",
            item = "Khasaanda Defeated!", qty = 1 },
    })
    print(LABEL .. ": complete")
end

function M.main()
    run()
    return true
end

M.KhasaandaTroll = M.main

if IS_MAIN then
    M.main()
end

return M
