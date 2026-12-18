--- name: Mysterious Dungeon
--- keywords: story, throne of darkness, mysterious dungeon, skudly, stranger

-- Mysterious Dungeon, ported from CoreToD.MysteriousDungeon.
-- Quests 5438-5451 escape the dungeon and shut up every
-- Knight of the Throne of Darkness.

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
        error("MysteriousDungeon: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("MysteriousDungeon: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("MysteriousDungeon: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("MysteriousDungeon: " .. tostring(err), 0) end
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
            error("MysteriousDungeon: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("MysteriousDungeon: quest " .. id .. " " .. tostring(err), 0)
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
            error("MysteriousDungeon: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5451) then
        print("MysteriousDungeon: already complete")
        return
    end

    mapItemQuest(5438, "mysteriousdungeon", { 4818 })
    killQuest(5439, "mysteriousdungeon", {
        { monster = "Skudly", item = "Skudly Defeated", qty = 1 },
    })
    mapItemQuest(5440, "mysteriousdungeon", { 4808 })
    mapItemQuest(5441, "mysteriousdungeon", { 4809 })
    mapItemQuest(5442, "mysteriousdungeon",
        { 4810, 4811, 4812, 4813, 4814, 4815, 4816 })
    mapItemQuest(5443, "mysteriousdungeon", { 4817 })
    killQuest(5444, "mysteriousdungeon", {
        { monster = "Skudly", item = "Skudly Defeated", qty = 1 },
    })
    killQuest(5445, "mysteriousdungeon", {
        { monster = "Mysterious Stranger", item = "Mysterious Stranger Defeated", qty = 1 },
    })
    killQuest(5446, "mysteriousdungeon", {
        { monster = "Vaden", item = "Vaden Defeated", qty = 1 },
    })
    killQuest(5447, "mysteriousdungeon", {
        { monster = "Xeight", item = "Xeight Defeated", qty = 1 },
    })
    killQuest(5448, "mysteriousdungeon", {
        { monster = "Ziri", item = "Ziri Defeated", qty = 1 },
    })
    killQuest(5449, "mysteriousdungeon", {
        { monster = "Pax", item = "Pax Defeated", qty = 1 },
    })
    killQuest(5450, "mysteriousdungeon", {
        { monster = "Sekt", item = "Sekt Defeated", qty = 1 },
    })
    killQuest(5451, "mysteriousdungeon", {
        { monster = "Scarletta", item = "Groglurk Defeated", qty = 1 },
    })
    print("MysteriousDungeon: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
