--- name: Antique Shop
--- keywords: story, throne of darkness, antique shop, cursedshop, arcane sentinel

-- Antique Shop, ported from CoreToD.AntiqueShop.
-- Quests 5428-5434 clear the cursed artifact shop and
-- defeat the Arcane Sentinel.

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
        error("AntiqueShop: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("AntiqueShop: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("AntiqueShop: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("AntiqueShop: " .. tostring(err), 0) end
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
            error("AntiqueShop: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("AntiqueShop: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




-- Chain quests whose item arrives on accept (offerings, arena tokens):
-- wait for readiness instead of turning in blind.
local function offeringQuest(id)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= 30000 then
            error("AntiqueShop: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5434) then
        print("AntiqueShop: already complete")
        return
    end

    mapItemQuest(5428, "cursedshop", { 4803 })
    killQuest(5429, "cursedshop", {
        { monster = "Antique Chair", item = "Antique Chair Defeated", qty = 1 },
    })
    killQuest(5430, "cursedshop", {
        { monster = "UnDresser", item = "UnDresser Defeated", qty = 1 },
    })
    killQuest(5431, "cursedshop", {
        { monster = "Writing Desk", item = "Writing Desk Defeated", qty = 1 },
    })
    killQuest(5432, "cursedshop", {
        { monster = "Grandfather Clock", item = "Grandfather Clock Defeated", qty = 1 },
    })
    mapItemQuest(5433, "cursedshop", { 4804, 4805 })
    mapItemQuest(5434, "cursedshop", { 4806 }, {
        { monster = "Arcane Sentinel", item = "Darkwood's Robe", qty = 1 },
    })
    print("AntiqueShop: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
