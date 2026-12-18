--- name: Junkheap
--- keywords: story, shadows of war, junkheap, niknak, magpie

-- Junkheap, ported from CoreSoW.Junkheap.
-- Quests 6961-6974 charge the portals, free Niknak and take
-- the portal back through the Junkhoard.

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
        error("Junkheap: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Junkheap: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Junkheap: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Junkheap: " .. tostring(err), 0) end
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
            error("Junkheap: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Junkheap: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(6974) then
        print("Junkheap: already complete")
        return
    end

    mapItemQuest(6961, "junkheap", { 6500 })
    killQuest(6962, "junkheap", {
        { monster = "Magpie", item = "Magpies Squished", qty = 10 },
    })
    mapItemQuest(6963, "junkheap", { 6501 }, {
        { monster = "Tiny Manifestation", item = "Tiny Energy", qty = 8 },
    })
    mapItemQuest(6964, "junkheap", { 6502 })
    mapItemQuest(6965, "junkheap", { 6503 }, {
        { monster = "Shadowflame Scout", item = "Niknak's Key", qty = 1 },
    })
    killQuest(6966, "junkheap", {
        { monster = "Shadow Imp", item = "Shadows Slain", qty = 10 },
    })
    killQuest(6967, "junkheap", {
        { monster = "Dark Treeant", item = "Wood Plank", qty = 8 },
    })
    killQuest(6968, "junkheap", {
        { monster = "Shadow Imp", item = "Salve Weed", qty = 2 },
        { monster = "Shadow Imp", item = "Healing Potion", qty = 3 },
    })
    mapItemQuest(6969, "junkheap", { 6504 })
    killQuest(6970, "junkheap", {
        { monster = "Dark Treeant", item = "Questionable Fruit", qty = 5 },
        { monster = "Shadowflame Scout", item = "Canteen", qty = 5 },
    })
    killQuest(6971, "junkheap", {
        { monster = "Shadow Imp", item = "Imp Ink", qty = 7 },
    })
    killQuest(6972, "junkheap", {
        { monster = "Shadowflame Bruiser", item = "Shadowflame Bruiser Defeated", qty = 1 },
    })
    killQuest(6973, "junkheap", {
        { monster = "Shadowflame Yulgar", item = "Yulgar Defeated", qty = 1 },
    })
    mapItemQuest(6974, "junkhoard", { 6505 })
    print("Junkheap: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
