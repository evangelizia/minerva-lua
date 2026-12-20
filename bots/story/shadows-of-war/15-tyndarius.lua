--- name: Tyndarius
--- keywords: story, shadows of war, tyndarius, fire plane, warfury

-- Tyndarius, ported from CoreSoW.Tyndarius.
-- Quests 8125-8243 fight through the Fire Plane war, the invasion
-- of Swordhaven, War Training and the Fire Avatar.
--
-- Running this chapter alone first runs Shadows of War chapters
-- 1-14 (completed chapters skip), the way Skua's Tyndarius()
-- calls InnerShadows() before its own quests. Without it, an
-- account that has not done the earlier chapters can stall or
-- refuse deep in the chapter with nothing in the console but
-- the first failed quest.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Tyndarius: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Tyndarius: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Tyndarius: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Tyndarius: " .. tostring(err), 0) end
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
            error("Tyndarius: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Tyndarius: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end



local function run()
    if completedBefore(8243) then
        print("Tyndarius: already complete")
        return
    end

    local called, result = pcall(function() return SoWStory.through(14) end)
    if not called then
        error("Tyndarius: Shadows of War chapters 1-14 did not complete: "
            .. tostring(result), 0)
    end
    if result == false then
        error("Tyndarius: Shadows of War chapters 1-14 did not complete", 0)
    end

    killQuest(8125, "fireplanewar", {
        { monster = "Shadowflame Soldier", item = "War Medal", qty = 5 },
    })
    killQuest(8126, "fireplanewar", {
        { monster = "Shadowflame Soldier", item = "Mega War Medal", qty = 3 },
    })
    killQuest(8127, "fireplanewar", {
        { monster = "Shadefire Onslaught", item = "Onslaughts Defeated", qty = 5 },
    })
    killQuest(8128, "fireplanewar", {
        { monster = "Shadowflame Soldier", item = "Soldiers Defeated", qty = 5 },
    })
    mapItemQuest(8129, "fireplanewar", { 8523 }, {
        { monster = "Shadowflame Soldier", item = "Battles Turned", qty = 5 },
    })
    killQuest(8130, "fireplanewar", {
        { monster = "Shadefire Onslaught", item = "Enemies Defeated", qty = 10 },
    })
    killQuest(8131, "fireplanewar", {
        { monster = "ShadowClaw", item = "ShadowClaw Defeated", qty = 1 },
    })
    killQuest(8132, "fireplanewar", {
        { monster = "Shadefire Elemental", item = "Shadefire Elementals Defeated", qty = 5 },
    })
    mapItemQuest(8133, "fireplanewar", { 8524 }, {
        { monster = "Living Shadowflame", item = "Shadowflame Removed", qty = 5 },
    })
    killQuest(8134, "fireplanewar", {
        { monster = "Living Shadowflame", item = "Living Shadowflame Defeated", qty = 5 },
    })
    killQuest(8135, "fireplanewar", {
        { monster = "ShadowFlame Phedra", item = "ShadowFlame Phedra Defeated", qty = 1 },
    })
    killQuest(8136, "shadowfireplane", {
        { monster = "Living Shadowflame", item = "Energy Gathered", qty = 6 },
    })
    mapItemQuest(8137, "shadowfireplane", { 8544 })
    killQuest(8138, "shadowfireplane", {
        { monster = "Onslaught Knight", item = "Fire Avatar Spark", qty = 4 },
    })
    mapItemQuest(8139, "shadowfireplane", { 8542 })
    bot.wait(5000)
    mapItemQuest(8140, "shadowfireplane", { 8543 }, {
        { cell = "r6", pad = "Left", monster = "Shadow Wing",
          item = "Shadow Flamewing Defeated", qty = 2 },
        { cell = "r6", pad = "Left", monster = "Shadowfire Summoner",
          item = "Shadowfire Summoner Defeated", qty = 1 },
    })
    killQuest(8141, "shadowfireplane", {
        { monster = "Shadowfire Corporal", item = "Shadowfire Corporal Defeated", qty = 5 },
        { monster = "Onslaught Knight", item = "Onslaught Knight Defeated", qty = 5 },
    })
    killQuest(8142, "shadowfireplane", {
        { monster = "Shadowfire Tiger", item = "Shadowfire Tiger Defeated", qty = 6 },
    })
    killQuest(8143, "shadowfireplane", {
        { monster = "Shadowfire Corporal", item = "Enemies Cleared", qty = 10 },
    })
    killQuest(8144, "shadowfireplane", {
        { monster = "Elius", item = "Elius Defeated", qty = 1 },
    })
    killQuest(8179, "fireinvasion", {
        { monster = "Onslaught Knight", item = "Knight Extinguished", qty = 10 },
    })
    mapItemQuest(8180, "fireinvasion", { 8728 }, {
        { monster = "Shadowfire Tiger", item = "Tiger Slain", qty = 10 },
    })
    killQuest(8181, "fireinvasion", {
        { monster = "Shadefire Cavalry", item = "Rider Defeated", qty = 1 },
    })
    killQuest(8182, "fireinvasion", {
        { monster = "Shadowfire Corporal", item = "Corporal Slain", qty = 10 },
    })
    mapItemQuest(8183, "fireinvasion", { 8729 }, {
        { monster = "Shadefire Elemental", item = "Shadefire Elemental Slain", qty = 7 },
    })
    killQuest(8184, "fireinvasion", {
        { monster = "Shadefire Major", item = "Major Defeated", qty = 1 },
    })
    killQuest(8185, "fireinvasion", {
        { cell = "r8", pad = "Top", monster = "Shadefire Elemental",
          item = "Elemental Slain", qty = 7 },
        { cell = "r7", pad = "Top", monster = "Shadowfire Tiger",
          item = "Tiger Slain", qty = 7 },
    })
    killQuest(8186, "fireinvasion", {
        { monster = "Living Shadowflame", item = "Shade Extinguished", qty = 10 },
    })
    killQuest(8187, "fireinvasion", {
        { monster = "Shadefire Colonel", item = "Colonel Defeated", qty = 1 },
    })
    killQuest(8188, "fireinvasion", {
        { monster = "Living Shadowflame", item = "Flame Extinguished", qty = 10 },
    })
    killQuest(8189, "fireinvasion", {
        { monster = "Onslaught Knight", item = "Knight Slain", qty = 10 },
    })
    killQuest(8190, "fireinvasion", {
        { monster = "Shadefire General", item = "General Defeated", qty = 3 },
    })
    killQuest(8191, "fireinvasion", {
        { monster = "Shadowflame Kyron", item = "Shadowflame Kyron Defeated", qty = 1 },
    })
    killQuest(8192, "fireinvasion", {
        { monster = "Living Shadowflame", item = "ShadowFlame Tag", qty = 15 },
        { monster = "Shadefire Cavalry", item = "Corrupted Badge", qty = 3 },
    })
    killQuest(8193, "wartraining", {
        { monster = "Simulated Shadefire", item = "Simulated Shadefire Defeated", qty = 6 },
    })
    mapItemQuest(8194, "wartraining", { 8746 })
    killQuest(8195, "wartraining", {
        { monster = "Simulated Major", item = "Simulated Major Defeated", qty = 6 },
    })
    killQuest(8196, "wartraining", {
        { monster = "Simulated Elius", item = "Simulated Elius Defeated", qty = 1 },
    })
    killQuest(8197, "wartraining", {
        { monster = "Simulated Fire", item = "Simulated Fires Put Out", qty = 6 },
    })
    killQuest(8198, "wartraining", {
        { monster = "Simulated Elemental", item = "Elemental Extinguished", qty = 6 },
    })
    killQuest(8199, "wartraining", {
        { monster = "Simulated Fire", item = "Past Overcome", qty = 10 },
    })
    killQuest(8200, "wartraining", {
        { monster = "Fire Champion", item = "Galanoth Defeated", qty = 1 },
    })
    killQuest(8201, "wartraining", {
        { monster = "Warfury Soldier", item = "Soldiers Faced", qty = 10 },
    })
    killQuest(8202, "wartraining", {
        { monster = "Warfury Elite", item = "Elite Warfuries Defeated", qty = 10 },
    })
    killQuest(8203, "wartraining", {
        { monster = "Varga", item = "Varga Defeated", qty = 1 },
    })
    killQuest(8204, "wartraining", {
        { monster = "Warfury Soldier", item = "Warfury Training", qty = 30 },
    })
    killQuest(8233, "fireavatar", {
        { monster = "Shadefire Colonel", item = "Colonel Defeated", qty = 6 },
    })
    killQuest(8234, "fireavatar", {
        { monster = "Shadefire Major", item = "Major Defeated", qty = 6 },
    })
    mapItemQuest(8235, "fireavatar", { 8859 })
    killQuest(8236, "fireavatar", {
        { monster = "Shadefire Cavalry", item = "Cavalry Defeated", qty = 6 },
    })
    killQuest(8237, "fireavatar", {
        { monster = "Shadefire Colonel", item = "Path Cleared", qty = 10 },
    })
    killQuest(8238, "fireavatar", {
        { monster = "Elius", item = "Elius Defeated", qty = 1 },
    })
    killQuest(8239, "fireavatar", {
        { monster = "Living Shadowflame", item = "Living Shadowflame Defeated", qty = 5 },
    })
    killQuest(8240, "fireavatar", {
        { monster = "Shadefire Elemental", item = "Shadefire Elemental Defeated", qty = 5 },
    })
    killQuest(8241, "fireavatar", {
        { cell = "r8", pad = "Left", monster = "Shadow Lava",
          item = "Shadow Lava Defeated", qty = 8 },
    })
    killQuest(8242, "fireavatar", {
        { cell = "r7", pad = "Left", monster = "Living Shadowflame",
          item = "Power Restored", qty = 10 },
    })
    killQuest(8243, "fireavatar", {
        { monster = "Fire Orb", item = "Fire Orb Defeated", qty = 2 },
        { monster = "Avatar Tyndarius", item = "Avatar Tyndarius Defeated", qty = 1 },
    })
    print("Tyndarius: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
