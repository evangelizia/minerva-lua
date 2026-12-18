--- name: ShadowFlame
--- keywords: story, shadows of war, shadowflame, worlds core, mask of tranquility

-- ShadowFlame, ported from CoreSoW.ShadowFlame.
-- Quests 8956-8965 follow the paths of the World's Core
-- to the Mask of Tranquility.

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
        error("ShadowFlame: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ShadowFlame: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ShadowFlame: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ShadowFlame: " .. tostring(err), 0) end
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
            error("ShadowFlame: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ShadowFlame: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(8965) then
        print("ShadowFlame: already complete")
        return
    end

    mapItemQuest(8956, "worldscore", { 10877 }, {
        { monster = "False Wyvern", item = "Disintegrating Scale", qty = 10 },
    })
    mapItemQuest(8957, "worldscore", { 10878 }, {
        { monster = "Elemental Attempt", item = "Pulsating Mana Residue", qty = 12 },
    })
    mapItemQuest(8958, "worldscore", { 10879 }, {
        { monster = "Infernal Mockery", item = "Waxen Horns", qty = 12 },
    })
    mapItemQuest(8959, "worldscore", { 10880 }, {
        { monster = "Infernal Mockery", item = "Infernal Shoved", qty = 10 },
    })
    mapItemQuest(8960, "worldscore", { 10881 }, {
        { monster = "Elemental Attempt", item = "Vanquished Elemental", qty = 14 },
    })
    mapItemQuest(8961, "worldscore", { 10882 })
    killQuest(8962, "worldscore", {
        { monster = "Crystalized Mana", item = "Trembling Mana Stone", qty = 10 },
    })
    mapItemQuest(8963, "worldscore", { 10883 }, {
        { monster = "Infernal Mockery", item = "Rubbery Wings", qty = 14 },
    })
    mapItemQuest(8964, "worldscore", { 10884 }, {
        { monster = "Elemental Attempt", item = "Sterile Mana", qty = 16 },
    })
    killQuest(8965, "worldscore", {
        { monster = "Mask of Tranquility", item = "Tranquility Defeated", qty = 1 },
    })
    print("ShadowFlame: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
