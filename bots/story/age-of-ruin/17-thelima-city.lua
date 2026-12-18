--- name: Thelima City
--- keywords: story, age of ruin, thelima city, thelimacity, flame of maleno

-- Thelima City, ported from CoreAOR.ThelimaCity.
-- Quests 10347-10356 run in thelimacity, ending at the Flame of
-- Maleno. Fights with the equipped class; Skua's Farm and Solo
-- class swaps are not ported.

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
        error("ThelimaCity: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ThelimaCity: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ThelimaCity: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ThelimaCity: " .. tostring(err), 0) end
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
            error("ThelimaCity: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ThelimaCity: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(10356) then
        print("ThelimaCity: already complete")
        return
    end

    mapItemQuest(10347, "thelimacity", { 14770, 14771 })

    killQuest(10348, "thelimacity", {
        { monster = "Noelle Knight", item = "Ruby Starpiece", qty = 15 },
    })

    mapItemQuest(10349, "thelimacity", { 14772, 14773 })

    completeQuest(10350, "thelimacity", {
        { monster = "Drow Soldier", item = "Black Glass Pendant", qty = 9 },
        { monster = "Dwarven Aegis", item = "Golden Ram Horn", qty = 9 },
    })

    mapItemQuest(10351, "thelimacity", { 14774 }, {
        { monster = "Maleno Match", item = "Ashen Key", qty = 1,
            cell = "r9", pad = "Left" },
    })

    mapItemQuest(10352, "thelimacity", { 14775 })

    killQuest(10353, "thelimacity", {
        { monster = "Maleno Elemental", item = "Maleno Bracelet", qty = 5 },
    })
    killQuest(10354, "thelimacity", {
        { monster = "Maleno Match", item = "Match's Key", qty = 1 },
    })

    completeQuest(10355, "thelimacity", {
        { monster = "Maleno Elemental", item = "Black Flame", qty = 3 },
        { monster = "Maleno Match", item = "Burnt Hair", qty = 12 },
    })

    killQuest(10356, "thelimacity", {
        { monster = "Flame of Maleno", item = "Flame of Maleno Defeated", qty = 1 },
    })

    print("ThelimaCity: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
