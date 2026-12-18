--- name: Cold Thunder
--- keywords: story, age of ruin, cold thunder, rumbling, storm queen

-- Cold Thunder, ported from CoreAOR.ColdThunder.
-- Quest 9832 finds the Avatar's Core, 9833 faces the unstable
-- Cold Thunder boss (Bananach's Last Will prepped, like Skua), and
-- 9851 closes the saga at Termina Temple.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local POTION_SHOP = 2467
local POTION_NAME = "Bananach's Last Will"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("ColdThunder: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ColdThunder: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ColdThunder: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ColdThunder: " .. tostring(err), 0) end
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
            error("ColdThunder: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ColdThunder: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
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
            engine.log("ColdThunder: " .. POTION_NAME .. " was already slotted")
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
        bot.wait(200)
    end
    error("ColdThunder: could not slot " .. POTION_NAME .. ": " .. tostring(result), 0)
end

local function defeatColdThunder()
    if completedBefore(9833) then return end
    local q = accept(9833)
    if not q then return end
    local shop = bot.shop(POTION_SHOP, "coldthunder")
    shop:open()
    if bot.inventory.count(POTION_NAME) < 1 then
        local bought, buyErr = shop:buy(POTION_NAME, 99)
        if not bought then
            error("ColdThunder: could not buy " .. POTION_NAME .. ": "
                .. tostring(buyErr), 0)
        end
        if not Shared.waitFor(POTION_NAME, 1) then
            error("ColdThunder: " .. POTION_NAME .. " did not arrive", 0)
        end
    end
    slotPotion()
    bot.combat.rules("Cold Thunder Avatar", "rules.cold-thunder")
    local ok, err = Shared.huntItem("coldthunder", {
        cell = "r3", pad = "Left", item = "Cold Thunder Defeated", qty = 1,
    })
    if not ok then
        error("ColdThunder: boss hunt failed: " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(9851) then
        print("ColdThunder: already complete")
        return
    end

    mapItemQuest(9832, "coldthunder", { 13403 })
    defeatColdThunder()
    mapItemQuest(9851, "terminatemple", { 13541, 13542 })
    print("ColdThunder: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
