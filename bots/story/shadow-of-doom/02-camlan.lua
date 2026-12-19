--- name: Camlan
--- keywords: story, shadow of doom, camlan, camlan forest, bellona, sleih

-- Camlan, ported from CoreShadowofDoom.Camlan. Quests
-- 9433-9443 (chain slot 525) in Camlan Forest, after Shadow
-- Battleon. Fights with the equipped class; Skua's Solo class
-- swaps are not ported, so bring a solo-capable class for
-- Metamorphosis Maw.
--
-- 9443 Cocooned Gold shares chain value 16 with 9442, so the
-- slot reads it complete once 9442 turns in; it is guarded
-- and run by server status instead. Bellona and Sleih (wiki:
-- each turns aggressive when its partner is attacked first)
-- are fought by placement id in r9, missing drop first, as
-- Skua does. opts.returnEarly stops after 9442, Skua's
-- ReturnEarly path (also what Lotus Tomb runs).

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local ShadowBattleon = require("bots.story.shadow-of-doom.01-shadow-battleon")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function statusCompleted(id)
    local q = bot.quest(id)
    q.ensureKnown()
    return q.status() == "completed"
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Camlan: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Camlan: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Camlan: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Camlan: " .. tostring(err), 0) end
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
            error("Camlan: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Camlan: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function tempHave(item)
    return bot.inventory.count(item, { temp = true }) >= 1
end

local function cocoonedGold(q)
    bot.drop.add("Bellona's Edict of War")
    bot.drop.add("Sleih's Changeling Records")
    bot.drop.add("Alchemic Snake Scale")
    bot.travel("camlan", "r9", "Left")
    while not (tempHave("Bellona's Edict of War")
        and tempHave("Sleih's Changeling Records")) do
        if bot.cell() ~= "r9" then
            bot.travel("camlan", "r9", "Left")
        end
        local bellona = bot.monster(22)
        local sleih = bot.monster(23)
        if not tempHave("Bellona's Edict of War") and bellona then
            bot.kill(22, { timeout = 120000 })
        elseif not tempHave("Sleih's Changeling Records") and sleih then
            bot.kill(23, { timeout = 120000 })
        elseif bellona then
            bot.kill(22, { timeout = 120000 })
        elseif sleih then
            bot.kill(23, { timeout = 120000 })
        else
            bot.wait(250)
        end
        bot.wait(200)
    end
    local ok, err = Shared.huntMonster("camlan", "Metamorphosis Maw",
        "Alchemic Snake Scale", 1, { timeout = false, quest = q })
    if not ok then
        error("Camlan: quest 9443 hunt Alchemic Snake Scale failed: "
            .. tostring(err), 0)
    end
    turnIn(q)
end

local function run(returnEarly)
    ShadowBattleon.main()

    -- 9443 is repeatable and shares slot value 16 with 9442, so neither
    -- its server status nor the slot alone proves it was ever turned in;
    -- Lotus Tomb (the next chapter on the same slot) being complete does.
    if statusCompleted(9443) or completedBefore(9920) then
        print("Camlan: already complete")
        return true
    end

    print("Camlan: cutscene will play, hunt will resume in a second")

    killQuest(9433, "camlan", {
        { monster = "Possessed Armor", item = "Tainted Plating", qty = 5 },
    })
    mapItemQuest(9434, "camlan", { 12249, 12250 }, {
        { monster = "Ouro Spawn", item = "Serpent Tongue", qty = 5 },
    })
    mapItemQuest(9435, "camlan", { 12251 }, {
        { monster = "Ouro Spawn", item = "Veiny Scale", qty = 3 },
        { monster = "Possessed Armor", item = "Black Steel", qty = 3 },
    })
    killQuest(9436, "camlan", {
        { monster = "Tainted Wraith", item = "Withered Cloth", qty = 2 },
    })
    mapItemQuest(9437, "camlan", { 12252, 12253, 12254 })
    killQuest(9438, "camlan", {
        { monster = "Doomed Elf", item = "Camlan Emblem", qty = 3 },
    })
    mapItemQuest(9439, "camlan", { 12255, 12256 }, {
        { monster = "Ouro Spawn", item = "Spawn Eye", qty = 2 },
    })
    killQuest(9440, "camlan", {
        { monster = "Doomed Elf", item = "Elven Blood", qty = 1 },
    })
    killQuest(9441, "camlan", {
        { monster = "Bellona", item = "Crushed Light Pendant", qty = 1 },
        { monster = "Sleih", item = "Cracked Light Crystal", qty = 1 },
    })
    print("Camlan: good luck with this ultra (Metamorphosis Maw)")
    killQuest(9442, "camlan", {
        { monster = "Metamorphosis Maw", item = "Maw Defeated", qty = 1 },
    })

    if returnEarly then
        print("Camlan: stopping after 9442 (returnEarly)")
        return true
    end

    if not statusCompleted(9443) then
        local q = accept(9443)
        if q then cocoonedGold(q) end
    end
    print("Camlan: complete")
    return true
end

-- opts.returnEarly stops after 9442, Skua's ReturnEarly path.
function M.main(opts)
    opts = opts or {}
    return run(opts.returnEarly)
end

if IS_MAIN then
    M.main()
end

return M
