--- name: Xiang
--- keywords: story, chaos, xiang, overworld, mirror realm, 13 lords of chaos

-- Xiang, the eleventh Lord of Chaos, ported from Core13LoC.Xiang.
-- Quests 2909-2932, 3166-3172 and 3183-3189 run through Battleoff,
-- Brightfall, Overworld, RedDeath Swamp, Battleon Town and Mirror Realm.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local DAGE_MAP_ITEM = 1804
local MEET_WITH_DAGE = 17480

local POTION_SHOP = 774
local POTION_ITEM = 20771
local POTION_NAME = "Shriekward Potion"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Xiang: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Xiang: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Xiang: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function travel(map)
    local arrived, joinErr = bot.travel(map)
    if arrived == false then
        error("Xiang: could not join " .. tostring(map) .. ": " .. tostring(joinErr), 0)
    end
    if bot.player.map == nil
        or tostring(bot.player.map):lower() ~= tostring(map):lower() then
        error("Xiang: could not join " .. tostring(map), 0)
    end
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Xiang: " .. tostring(err), 0) end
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
            error("Xiang: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Xiang: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

-- The overworld map grants Meet with Dage when quest slot 122 is at 9 and
-- completes 2918 itself, which starts a cutscene on the host client. Fetch
-- the item on overworld, then accept and finish 2918 on Brightfall instead.
local function speakToDage()
    if completedBefore(2918) then return end
    if bot.inventory.count(MEET_WITH_DAGE) < 1 then
        travel("overworld")
        local started = engine.now()
        local nextSend = 0
        while bot.inventory.count(MEET_WITH_DAGE) < 1 do
            if engine.now() - started >= MAP_ITEM_TIMEOUT then
                error("Xiang: Meet with Dage did not arrive in overworld", 0)
            end
            if engine.now() >= nextSend then
                engine.send("getMapItem", DAGE_MAP_ITEM)
                nextSend = engine.now() + MAP_ITEM_PACE
            end
            bot.wait(250)
        end
    end
    if bot.player.map ~= nil
        and tostring(bot.player.map):lower() == "overworld" then
        travel("brightfall")
    end
    local q = accept(2918)
    if not q then
        -- The overworld map may have completed 2918 itself while fetching
        -- the item; then there is nothing left to turn in.
        if completedBefore(2918) then return end
        error("Xiang: quest 2918 did not accept", 0)
    end
    turnIn(q)
end

local function repeatableQuest(id, map, monster, item, rewardName, rewardId)
    if bot.inventory.count(rewardId) >= 1 then return end
    local q = accept(id)
    if not q then
        error("Xiang: quest " .. id .. " did not accept", 0)
    end
    local ok, err = Shared.huntItem(map, {
        monster = monster,
        item = item,
        qty = 5,
    })
    if not ok then
        error("Xiang: quest " .. id .. " hunt " .. tostring(item)
            .. " failed: " .. tostring(err), 0)
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        error("Xiang: quest " .. id .. " turn-in failed: " .. tostring(turnErr), 0)
    end
    if not Shared.waitFor(rewardId, 1) then
        error("Xiang: quest " .. id .. " reward " .. tostring(rewardName)
            .. " did not arrive", 0)
    end
end

local function sellPotions()
    if bot.inventory.count(POTION_ITEM) < 1 then return end
    local entry = engine.inventory.lookup(POTION_ITEM, "bag")
    if entry and entry.equip then
        engine.send("unequipItem", POTION_ITEM)
        bot.wait(750)
    end
    local shop = bot.shop(POTION_SHOP, "mirrorportal")
    shop:open()
    local count = bot.inventory.count(POTION_ITEM)
    if count < 1 then return end
    local sold, err = bot.inventory.sell(POTION_NAME, count)
    if not sold then
        error("Xiang: could not sell " .. POTION_NAME .. ": " .. tostring(err), 0)
    end
    local started = engine.now()
    while bot.inventory.count(POTION_ITEM) > 0 do
        if engine.now() - started >= 10000 then
            error("Xiang: " .. POTION_NAME .. " was not sold", 0)
        end
        bot.wait(100)
    end
end

-- Slotting a potion locks the client for five seconds. Buying happens just
-- before the fight, so wait it out now and enter combat with the slot ready.
local function slotPotion()
    local started = engine.now()
    local result
    while engine.now() - started < 5000 do
        local slotted = engine.inventory.potion
        if slotted and slotted.name == POTION_NAME then
            -- Already slotted: calling potion() here would use it before
            -- the fight and leave the slot empty for the warning.
            engine.log("Xiang: " .. POTION_NAME .. " was already slotted")
            bot.wait(5200)
            return
        end
        local ok, value = pcall(bot.combat.potion, POTION_NAME)
        result = ok and value or tostring(value)
        if result == "wait" then
            bot.wait(5200)
            return
        elseif result == "cooldown" then
            return
        end
        -- The host client can lag the bag update by a tick.
        bot.wait(200)
    end
    error("Xiang: could not slot " .. POTION_NAME .. ": " .. tostring(result), 0)
end

local function run()
    if completedBefore(3189) then
        print("Xiang: already complete")
        return
    end

    mapItemQuest(2909, "battleoff", { 1779 })
    mapItemQuest(2910, "battleoff", { 1780 })
    killQuest(2911, "battleoff", {
        { monster = "Evil Moglin", item = "Battery", qty = 4 },
    })
    killQuest(2912, "battleoff", {
        { monster = "Evil Moglin", item = "Magna-Gem", qty = 1 },
    })
    killQuest(2913, "brightfall", {
        { monster = "Undead Minion", item = "Minions Defeated", qty = 8 },
    })
    killQuest(2914, "brightfall", {
        { monster = "Undead Mage", item = "Mages Defeated", qty = 8 },
    })
    mapItemQuest(2915, "brightfall", { 1781 })
    mapItemQuest(2916, "brightfall", { 1782 })
    killQuest(2917, "brightfall", {
        { monster = "Painadin Overlord", item = "Painadin Defeated", qty = 1 },
    })

    speakToDage()

    killQuest(2919, "overworld", {
        { monster = "Undead Minion", item = "Quality Weapon", qty = 5 },
    })
    killQuest(2920, "overworld", {
        { monster = "Undead Minion", item = "Souls Freed", qty = 3 },
    })
    killQuest(2921, "overworld", {
        { monster = "Undead Minion", item = "Signet Ring", qty = 1 },
    })
    killQuest(2922, "overworld", {
        { monster = "Undead Mage", item = "Souls Freed", qty = 3 },
    })
    mapItemQuest(2923, "overworld", { 1800 })
    killQuest(2924, "overworld", {
        { monster = "Undead Bruiser", item = "Souls Freed", qty = 3 },
    })
    killQuest(2925, "overworld", {
        { monster = "Undead Bruiser", item = "Battle Plans", qty = 1 },
    })
    killQuest(2926, "overworld", {
        { monster = "Undead Minion", item = "Souls Freed", qty = 3 },
    })
    mapItemQuest(2927, "overworld", { 1801 })
    killQuest(2928, "overworld", {
        { monster = "Undead Minion", item = "Souls Freed", qty = 3 },
    })
    killQuest(2929, "overworld", {
        { monster = "Undead Minion", item = "Doomfire", qty = 10 },
    })
    killQuest(2930, "overworld", {
        { monster = "Undead Minion", item = "Souls Freed", qty = 3 },
    })
    mapItemQuest(2931, "overworld", { 1802 })
    killQuest(2932, "overworld", {
        { monster = "Undead Artix", item = "Artix Defeated", qty = 1 },
    })

    killQuest(3166, "reddeath", {
        { monster = "Fire Leech", item = "Monstrous Life Force", qty = 6 },
    })
    mapItemQuest(3167, "reddeath", { 2178, 2179 }, {
        { monster = "RedDeath Moglin", item = "Boneweed", qty = 5 },
    })
    mapItemQuest(3168, "reddeath", { 2180 })
    killQuest(3169, "reddeath", {
        { monster = "Fire Leech", item = "Flame Gland", qty = 8 },
    })
    killQuest(3170, "reddeath", {
        { monster = "Grim Widow", item = "Sticky Webbing", qty = 10 },
    })
    killQuest(3171, "reddeath", {
        { monster = "Swamp Wraith", item = "Viscous Ectoplasm", qty = 10 },
    })
    killQuest(3172, "reddeath", {
        { monster = "Swamp Wraith", item = "Spectral Energy", qty = 12 },
    })

    mapItemQuest(3183, "battleontown", { 2203 })

    if not completedBefore(3188) then
        if not completedBefore(3187) then
            local q = accept(3187)
            if not q then
                error("Xiang: quest 3187 did not accept", 0)
            end
            repeatableQuest(3184, "earthstorm", "Shard Spinner",
                "Reflective Fragment", "Perfect Prism", 20890)
            repeatableQuest(3185, "bloodtuskwar", "Chaotic Horcboar",
                "Vials of Blood", "Unchaorrupted Sample", 20891)
            repeatableQuest(3186, "bloodtuskwar", "Chaos Tigriff",
                "Feathers", "Harpy Feather", 20892)
            travel("mirrorportal")
            turnIn(q)
        end
        sellPotions()
        print("Xiang: resetting mirrorportal for the Chaos Harpy")
        travel("whitemap")
        travel("mirrorportal")
    end

    if not completedBefore(3188) then
        local q = accept(3188)
        if not q then
            error("Xiang: quest 3188 did not accept", 0)
        end
        local shop = bot.shop(POTION_SHOP, "mirrorportal")
        shop:open()
        if bot.inventory.count(POTION_ITEM) < 1 then
            local bought, buyErr = shop:buyId(POTION_ITEM, 99)
            if not bought then
                error("Xiang: could not buy " .. POTION_NAME .. ": " .. tostring(buyErr), 0)
            end
            if not Shared.waitFor(POTION_ITEM, 1) then
                error("Xiang: " .. POTION_NAME .. " did not arrive", 0)
            end
        end
        slotPotion()
        bot.combat.rules("Chaos Harpy", "rules.chaos-harpy")
        local ok, err = Shared.huntItem("mirrorportal", {
            cell = "r3",
            pad = "Left",
            monster = "Chaos Harpy",
            item = "Chaos Harpy Defeated",
            qty = 1,
        })
        if not ok then
            error("Xiang: Chaos Harpy hunt failed: " .. tostring(err), 0)
        end
        turnIn(q)
    end

    sellPotions()

    killQuest(3189, "mirrorportal", {
        { cell = "r4", pad = "Right", monster = "Chaos Lord Xiang",
          item = "Chaos Lord Xiang Defeated", qty = 1 },
    })
    print("Xiang: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
