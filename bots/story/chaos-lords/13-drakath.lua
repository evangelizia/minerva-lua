--- name: Drakath
--- keywords: story, chaos, drakath, finale, 13th lord of chaos

-- Drakath, the thirteenth Lord of Chaos, ported from Core13LoC.Hero.
-- Quests 3578-3881 recap the twelve lords, fight through the Finale and
-- Shadowattack, then face Drakath and the Champion across Final Battle,
-- Chaos Realm and the Final Showdown.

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
        error("Drakath: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Drakath: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Drakath: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function travel(map, cell, pad)
    local arrived, joinErr = bot.travel(map, cell, pad)
    if arrived == false then
        error("Drakath: could not join " .. tostring(map) .. ": " .. tostring(joinErr), 0)
    end
    if bot.player.map == nil
        or tostring(bot.player.map):lower() ~= tostring(map):lower() then
        error("Drakath: could not join " .. tostring(map), 0)
    end
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Drakath: " .. tostring(err), 0) end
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
            error("Drakath: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Drakath: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

-- The Champion of Chaos map item only grants once the ia1/20 Chaos Lord
-- achievement is recorded; set it from NPC2 in the Finale like the client
-- does at the ceremony.
local function becomeChaosLord()
    if completedBefore(3795) then return end
    travel("newfinale", "NPC2", "Left")
    if bot.isHost() then
        pcall(engine.call, "call", "world.setAchievement", { "ia1", 20 })
    else
        engine.send("setAchievement", "ia1", 20, 1)
    end
end

-- Shadowattack keeps cutscene state between runs; reset through whitemap
-- so the lair door and Death start fresh.
local function resetShadowAttack()
    bot.wait(2500)
    travel("whitemap")
    bot.wait(2500)
    travel("shadowattack")
    bot.wait(2500)
end

local function run()
    if completedBefore(3881) then
        print("Drakath: already complete")
        return
    end

    chainQuest(3578)
    chainQuest(3579)
    chainQuest(3580)
    chainQuest(3581)
    chainQuest(3582)
    chainQuest(3583)
    chainQuest(3584)
    chainQuest(3585)
    chainQuest(3586)
    chainQuest(3587)
    chainQuest(3588)
    chainQuest(3589)
    chainQuest(3590)
    chainQuest(3591)

    chainQuest(3764)
    mapItemQuest(3765, "mountdoomskull", { 2726 })
    chainQuest(3766)
    chainQuest(3779)

    killQuest(3781, "newfinale", {
        { monster = "Alliance Virago", item = "Alliance Defeated in Willowcreek", qty = 13 },
    })
    killQuest(3788, "newfinale", {
        { monster = "Chaos Challenger", item = "Chaos Challenger Defeated", qty = 1 },
    })
    killQuest(3783, "newfinale", {
        { monster = "Alliance Virago", item = "Alliance Defeated in Doomwood", qty = 13 },
    })
    killQuest(3789, "newfinale", {
        { monster = "Chaorrupted Lycan Hunter",
          item = "Chaorrupted Lycan Hunter Defeated", qty = 1 },
    })
    killQuest(3785, "newfinale", {
        { monster = "Alliance Virago", item = "Alliance Defeated in Darkovia", qty = 13 },
    })
    killQuest(3790, "newfinale", {
        { monster = "Memory of Vampires", item = "Memory of Vampires Defeated", qty = 1 },
    })
    killQuest(3787, "newfinale", {
        { monster = "Alliance Virago", item = "Alliance Defeated in the Lair", qty = 17 },
    })

    chainQuest(3608)
    chainQuest(3618)
    chainQuest(3609)
    chainQuest(3610)
    chainQuest(3611)
    chainQuest(3612)
    chainQuest(3613)
    chainQuest(3614)
    chainQuest(3615)
    chainQuest(3616)
    chainQuest(3617)
    chainQuest(3619)

    chainQuest(3791)
    chainQuest(3792)
    killQuest(3794, "newfinale", {
        { monster = "Alliance Soldier", item = "Alliance Defeated in Battleon", qty = 20 },
    })

    becomeChaosLord()
    mapItemQuest(3795, "drakathfight", { 2894 })
    killQuest(3620, "shadowrise", {
        { monster = "Darkness Elemental", item = "Death's Minion Defeated", qty = 20 },
    })
    mapItemQuest(3796, "shadowrise", { 2895 })
    chainQuest(3797)

    resetShadowAttack()
    mapItemQuest(3798, "shadowattack", { 2896 })
    resetShadowAttack()
    killQuest(3799, "shadowattack", {
        { monster = "Death", item = "You Beat Death?!", qty = 1 },
    })

    if not completedBefore(3876) and not completedBefore(3875) then
        local q = accept(3875)
        if q then
            travel("confrontation")
            turnIn(q)
        end
    end
    killQuest(3876, "finalbattle", {
        { cell = "r1", pad = "Left", item = "Drakath Defeated", qty = 1 },
    })
    killQuest(3877, "finalbattle", {
        { cell = "r4", pad = "Left", item = "Drakath Defeated", qty = 1 },
    })
    killQuest(3878, "finalbattle", {
        { cell = "r9", pad = "Left", item = "Drakath Defeated", qty = 1 },
    })
    travel("whitemap")
    killQuest(3879, "chaosrealm", {
        { cell = "r24", pad = "Left", monster = "Alteon",
          item = "Chaos Lord Alteon Defeated", qty = 1 },
    })
    travel("whitemap")
    killQuest(3880, "chaoslord", {
        { cell = "r2", pad = "Left", item = "13th Lord of Chaos Defeated", qty = 1 },
    })
    travel("whitemap")
    killQuest(3881, "finalshowdown", {
        { cell = "r2", pad = "Left", item = "Prince Drakath Defeated", qty = 1 },
    })
    travel("whitemap")
    print("Drakath: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
