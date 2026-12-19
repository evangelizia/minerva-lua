--- name: Envy
--- keywords: story, seven deadly dragons, envy, dragoncrown, maloth, argo

-- Envy, ported from Core7DD.Envy.
-- Quests 5983-6005 through dragoncrown and maloth, confronting
-- the Dragon King Maloth.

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
        error("Envy: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Envy: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Envy: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Envy: " .. tostring(err), 0) end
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
        local ok, err = Shared.huntItem(map, need, { timeout = false })
        if not ok then
            error("Envy: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Envy: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(6005) then
        print("Envy: already complete")
        return
    end

    mapItemQuest(5983, "dragoncrown", { 5420 })
    mapItemQuest(5984, "dragoncrown", { 5421 })
    mapItemQuest(5985, "dragoncrown", { 5422 }, {
        { monster = "Fire Sprite", item = "Fire Sprites Slain", qty = 6 },
    })
    killQuest(5986, "dragoncrown", {
        { monster = "Llama", item = "Llamas Rustled", qty = 5 },
        { monster = "Rampaging Boar", item = "Boars Rustled", qty = 5 },
    })
    killQuest(5987, "dragoncrown", {
        { monster = "Rock Elemental", item = "Strong Rocks", qty = 10 },
        { monster = "Earth Elemental", item = "Sticky Mud", qty = 5 },
    })
    mapItemQuest(5988, "dragoncrown", { 5423 })
    mapItemQuest(5989, "dragoncrown", { 5424 })
    killQuest(5990, "dragoncrown", {
        { monster = "Torgat", item = "Torgat Defeated", qty = 1 },
    })
    killQuest(5991, "dragoncrown", {
        { monster = "Fressa", item = "Fressa Defeated", qty = 1 },
    })
    killQuest(5992, "dragoncrown", {
        { monster = "Radroth", item = "Radroth Defeated", qty = 1 },
    })
    killQuest(5993, "dragoncrown", {
        { monster = "Nizex", item = "Nizex Defeated", qty = 1 },
    })
    killQuest(5994, "dragoncrown", {
        { monster = "Tathu", item = "Tathu Defeated", qty = 1 },
    })
    killQuest(5995, "dragoncrown", {
        { monster = "Lanshen", item = "Lanshen Defeated", qty = 1 },
    })
    killQuest(5996, "dragoncrown", {
        { monster = "Ashax", item = "Ashax Defeated", qty = 1 },
    })
    killQuest(5997, "dragoncrown", {
        { monster = "Letori", item = "Letori Defeated", qty = 1 },
    })
    killQuest(5998, "dragoncrown", {
        { monster = "Nayzol", item = "Nayzol Defeated", qty = 1 },
    })
    killQuest(5999, "dragoncrown", {
        { monster = "Zathas", item = "Zathas Defeated", qty = 1 },
    })
    killQuest(6000, "dragoncrown", {
        { monster = "Argo", item = "Argo Defeated", qty = 1 },
    })
    killQuest(6001, "maloth", {
        { monster = "Ukki", item = "Ukki Defeated", qty = 1 },
    })
    killQuest(6002, "maloth", {
        { monster = "Kagan", item = "Kagan Defeated", qty = 1 },
    })
    killQuest(6003, "maloth", {
        { monster = "Golgar", item = "Golgar Defeated", qty = 1 },
    })
    killQuest(6004, "maloth", {
        { monster = "Golgar", item = "Final Word", qty = 1 },
        { monster = "Castle Guard", item = "First Word", qty = 1 },
        { monster = "Scroll Keeper", item = "Second Word", qty = 1 },
        { monster = "Nervous Serf", item = "Third Word", qty = 1 },
        { monster = "Locked Chest", item = "Fourth Word", qty = 1 },
    })
    killQuest(6005, "maloth", {
        { monster = "Maloth", item = "Maloth Defeated", qty = 1 },
    })
    print("Envy: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
