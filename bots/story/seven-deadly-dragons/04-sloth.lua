--- name: Sloth
--- keywords: story, seven deadly dragons, sloth, phlegnn, hazmat suit, quarantine

-- Sloth, ported from Core7DD.Sloth. Quests 5945-5960 in sloth,
-- curing the plague and facing the Actual Sloth Dragon. The
-- Hazmat Suit temp armor (quest 5944, through
-- bots/items/mysterious-egg's ensureHazmatSuit) is taken first for
-- the quarantine gate, as Skua does. Quest 5959 runs last, after
-- 5960, in Skua's order. Fights use the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local MysteriousEgg = require("bots.items.mysterious-egg")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Sloth: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Sloth: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Sloth: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Sloth: " .. tostring(err), 0) end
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
        local ok, err = Shared.huntItem(map, need, { timeout = false })
        if not ok then
            error("Sloth: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Sloth: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function buyStep(shopId, map, item, itemId)
    Shared.withdrawBank(item)
    if bot.inventory.count(item) + bot.inventory.count(item, "house") >= 1 then
        return true
    end
    local called, bought, err = pcall(function()
        if itemId then
            return bot.shop(shopId, map):buyId(itemId, 1)
        end
        return bot.shop(shopId, map):buy(item, 1)
    end)
    if not called then
        return false, item .. ": shop " .. shopId .. " failed: " .. tostring(bought)
    end
    if not bought then
        return false, item .. ": " .. tostring(err)
    end
    if not Shared.waitFor(item, 1, { timeout = 5000 }) then
        return false, item .. " did not arrive after buying it"
    end
    return true
end

local function run()
    if completedBefore(5959) then
        print("Sloth: already complete")
        return
    end

    local suited, suitErr = MysteriousEgg.ensureHazmatSuit()
    if not suited then
        error("Sloth: Hazmat Suit: " .. tostring(suitErr), 0)
    end

    mapItemQuest(5945, "sloth", { 5382 }, {
        { monster = "Plague Zombie", item = "Plague Zombie Defeated", qty = 10 },
    })
    killQuest(5946, "sloth", {
        { monster = "SnotGoblin", item = "Snot Sample", qty = 6 },
        { monster = "Wandering Plague", item = "Plague Sample", qty = 6 },
    })
    killQuest(5947, "sloth", {
        { monster = "Plague Zombie", item = "Captured Test Subject", qty = 1 },
    })
    mapItemQuest(5948, "sloth", { 5387 })
    killQuest(5949, "sloth", {
        { monster = "Marsh Thing", item = "Marsh Kelp", qty = 1 },
    })
    mapItemQuest(5950, "sloth", { 5383 })
    mapItemQuest(5951, "sloth", { 5389 })
    local boughtOk, boughtErr = Class.runQuest(5952, {
        { run = function() return buyStep(865, "dragonhame", "Airther Vitae") end },
        { run = function()
            return buyStep(1100, "embersea", "Health Potion", 1749)
        end },
    }, { waitChain = false, register_rewards = true })
    if not boughtOk then
        error("Sloth: quest 5952 failed: " .. tostring(boughtErr), 0)
    end
    mapItemQuest(5953, "sloth", { 5391 })
    killQuest(5954, "sloth", {
        { monster = "Plague Zombie", item = "Zombies Disinfected", qty = 10 },
    })
    mapItemQuest(5955, "sloth", { 5384 })
    mapItemQuest(5956, "sloth", { 5385 }, {
        { monster = "SnotGoblin Prime", item = "Snotgoblin Prime Defeated", qty = 1 },
    })
    killQuest(5957, "sloth", {
        { monster = "Phlegnn", item = "Phlegnn Defeated", qty = 1 },
    })
    killQuest(5958, "sloth", {
        { monster = "Cured Phlegnn", item = "Cured Phlegnn Slain", qty = 1 },
    })
    killQuest(5960, "sloth", {
        { monster = "Actual Sloth Dragon", item = "Actual Sloth Dragon Slain", qty = 1 },
    })
    killQuest(5959, "sloth", {
        { monster = "Mutated Plague", item = "Mutated Plague Slain", qty = 1 },
    })
    print("Sloth: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
