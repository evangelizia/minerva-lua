--- name: Shadowlord Keep
--- keywords: story, shadows of war, shadowlord keep, shadowflame

-- Shadowlord Keep, ported from CoreSoW.ShadowlordKeep.
-- Quests 6856-6864 fight through Shadowlord Keep and open the portal
-- to the Timestream.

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
        error("ShadowlordKeep: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ShadowlordKeep: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ShadowlordKeep: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ShadowlordKeep: " .. tostring(err), 0) end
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
            error("ShadowlordKeep: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ShadowlordKeep: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(6864) then
        print("ShadowlordKeep: already complete")
        return
    end

    mapItemQuest(6856, "shadowlordkeep", { 6390 }, {
        { monster = "Shadow Gunner", item = "Shadow Minion Defeated", qty = 10 },
    })
    killQuest(6857, "shadowlordkeep", {
        { monster = "Shadow Gunner", item = "Gunpowder", qty = 8 },
    })
    killQuest(6858, "shadowlordkeep", {
        { monster = "Shadow Mage", item = "Scrap of Cloth", qty = 8 },
        { monster = "Shadow Mage", item = "Torch", qty = 1 },
    })
    mapItemQuest(6859, "shadowlordkeep", { 6391 })
    killQuest(6860, "shadowlordkeep", {
        { monster = "Shadow Imp", item = "Shadow Creatures Defeated", qty = 10 },
    })
    killQuest(6861, "shadowlordkeep", {
        { monster = "Shadow Mage", item = "Potion of Shadow Sight", qty = 5 },
    })
    mapItemQuest(6862, "shadowlordkeep", { 6392 }, {
        { monster = "Stray Energy", item = "Stray Energy", qty = 8 },
    })
    killQuest(6863, "shadowlordkeep", {
        { monster = "Portal Guard", item = "Portal Guard Defeated", qty = 2 },
    })
    mapItemQuest(6864, "timestream", { 6393 })
    print("ShadowlordKeep: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
