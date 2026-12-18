--- name: Granite Cove
--- keywords: story, shadows of war, granite cove, blacksea, teja

-- Granite Cove, ported from CoreSoW.GraniteCove.
-- Quests 6873-6883 disguise the party among the Blacksea pirates,
-- then clear the Tattersail pirates and defeat Pirate Queen Teja.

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
        error("GraniteCove: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("GraniteCove: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("GraniteCove: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("GraniteCove: " .. tostring(err), 0) end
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
            error("GraniteCove: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("GraniteCove: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(6883) then
        print("GraniteCove: already complete")
        return
    end

    killQuest(6873, "granitecove", {
        { monster = "Blacksea Pirate", item = "Blacksea Armor", qty = 8 },
    })
    mapItemQuest(6874, "granitecove", { 6433 })
    mapItemQuest(6875, "granitecove", { 6434, 6435, 6436 })
    killQuest(6876, "granitecove", {
        { monster = "Jungle Treeant", item = "Missing Page", qty = 10 },
    })
    killQuest(6877, "granitecove", {
        { monster = "Island Monkey", item = "Monkey Beans", qty = 10 },
    })
    killQuest(6878, "granitecove", {
        { monster = "Jungle Treeant", item = "Palm Oil", qty = 5 },
    })
    killQuest(6879, "granitecove", {
        { monster = "Blacksea Pirate", item = "Sugar Packet", qty = 10 },
    })
    mapItemQuest(6880, "granitecove", { 6438 })
    killQuest(6881, "granitecove", {
        { monster = "Tattersail Pirate", item = "Tattersail Pirates Defeated", qty = 8 },
    })
    killQuest(6882, "granitecove", {
        { monster = "Blacktooth Bill", item = "Blacktooth Bill Defeated", qty = 1 },
    })
    killQuest(6883, "granitecove", {
        { monster = "Pirate Queen Teja", item = "Pirate Queen Teja Defeated", qty = 1 },
    })
    print("GraniteCove: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
