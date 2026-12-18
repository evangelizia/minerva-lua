--- name: Astravia
--- keywords: story, elegy of madness, darkon, astravia, eridani

-- Astravia, ported from CoreAstravia.Astravia. Quests 7993-8000
-- in Astravia. Fights with the equipped class; Skua's Solo
-- class swap before 7998 is not ported.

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
        error("Astravia: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Astravia: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Astravia: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Astravia: " .. tostring(err), 0) end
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
            error("Astravia: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Astravia: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(8000) then
        print("Astravia: already complete")
        return
    end

    killQuest(7993, "astravia", {
        { monster = "Monstrous Dove", item = "Monstrous Doves Slain", qty = 8 },
    })
    killQuest(7994, "astravia", {
        { monster = "Drago's Spy", item = "Spies Captured", qty = 8 },
    })
    mapItemQuest(7995, "astravia", { 8264, 8265, 8266 }, {
        { monster = "Astravian Mercenary", item = "Greedy Mercenaries", qty = 6 },
    })
    killQuest(7996, "astravia", {
        { cell = "r6", pad = "Bottom", monster = "Creature 27",
          item = "Creature 27 Slain", qty = 8 },
    })
    killQuest(7997, "astravia", {
        { monster = "Creature 28", item = "Creature 28 Slain", qty = 8 },
    })
    killQuest(7998, "astravia", {
        { monster = "Ti", item = "Ti Defeated", qty = 1 },
    })
    killQuest(7999, "astravia", {
        { monster = "Creature 27", item = "Obstacles Eradicated", qty = 8 },
    })
    killQuest(8000, "astravia", {
        { monster = "The Moon", item = "The Moon is Slain", qty = 1 },
    })
    print("Astravia: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
