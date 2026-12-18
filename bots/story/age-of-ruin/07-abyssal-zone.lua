--- name: Abyssal Zone
--- keywords: story, age of ruin, abyssal zone, abyssalzone, ashray

-- Abyssal Zone, ported from CoreAOR.AbyssalZone.
-- Quests 9306-9315 push through the Abyssal Zone to
-- defeat The Ashray.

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
        error("AbyssalZone: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("AbyssalZone: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("AbyssalZone: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("AbyssalZone: " .. tostring(err), 0) end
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
            error("AbyssalZone: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("AbyssalZone: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9315) then
        print("AbyssalZone: already complete")
        return
    end

    mapItemQuest(9306, "abyssalzone", { 11914 }, {
        { monster = "Kitefin Shark Bait", item = "Shark Fin", qty = 8 },
    })
    mapItemQuest(9307, "abyssalzone", { 11893, 11894 })
    killQuest(9308, "abyssalzone", {
        { monster = "Blighted Water", item = "Saturated Blight Water", qty = 8 },
    })
    mapItemQuest(9309, "abyssalzone", { 11895 }, {
        { monster = "Shadow Viscera", item = "Shadow Sample", qty = 7 },
    })
    killQuest(9310, "abyssalzone", {
        { monster = "Shadow Viscera", item = "Shadow Organs", qty = 6 },
        { monster = "Blighted Water", item = "Decayed Elemental Gem", qty = 6 },
    })
    mapItemQuest(9311, "abyssalzone", { 11896 }, {
        { monster = "Foam Scavenger", item = "Foamy Residue", qty = 10 },
    })
    mapItemQuest(9312, "abyssalzone", { 11897, 11898 })
    killQuest(9313, "abyssalzone", {
        { monster = "Necro Adipocere", item = "Waxy Adipocere", qty = 4 },
    })
    mapItemQuest(9314, "abyssalzone", { 11899 }, {
        { monster = "Necro Adipocere", item = "Necro Wax", qty = 3 },
        { monster = "Foam Scavenger", item = "Scavenger Tentacle", qty = 7 },
    })
    killQuest(9315, "abyssalzone", {
        { monster = "The Ashray", item = "The Ashray Vanquished", qty = 1 },
    })
    print("AbyssalZone: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
