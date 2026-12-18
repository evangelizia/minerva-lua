--- name: Bocklin Sanctum
--- keywords: story, lynaria, bocklin sanctum, bocklinsanctum, thronekeeper

-- Bocklin Sanctum, ported from CoreLynaria.BocklinSanctum.
-- Quests 10256-10265 search the Bocklin Sanctum and face
-- the Thronekeeper.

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
        error("BocklinSanctum: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("BocklinSanctum: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("BocklinSanctum: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("BocklinSanctum: " .. tostring(err), 0) end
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
            error("BocklinSanctum: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("BocklinSanctum: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end


local function run()
    if completedBefore(10265) then
        print("BocklinSanctum: already complete")
        return
    end

    killQuest(10256, "bocklinsanctum", {
        { monster = "Warped Revenant", item = "Warped Arrowheads", qty = 12 },
    })
    killQuest(10257, "bocklinsanctum", {
        { monster = "Faceless Ritualist", item = "Elemental Glamor Gem", qty = 9 },
    })
    mapItemQuest(10258, "bocklinsanctum", { 14478 })
    killQuest(10259, "bocklinsanctum", {
        { monster = "Faceless Ritualist", item = "Ritualist's Gold Rose", qty = 6 },
        { monster = "Warped Revenant", item = "Revenant Appeased", qty = 9 },
    })
    mapItemQuest(10260, "bocklinsanctum", { 14479 }, {
        { monster = "Tarnished Scion", item = "Scion's Crest", qty = 1 },
    })
    mapItemQuest(10261, "bocklinsanctum", { 14480 }, {
        { monster = "Ghostly Servant", item = "Ghost Appeased", qty = 15 },
    })
    killQuest(10262, "bocklinsanctum", {
        { monster = "Headless Rider", item = "Rider's Key", qty = 1 },
    })
    mapItemQuest(10263, "bocklinsanctum", { 14481, 14482 })
    killQuest(10264, "bocklinsanctum", {
        { monster = "Ghostly Servant", item = "Servant's Herb", qty = 12 },
        { monster = "Headless Rider", item = "Rider's Fleur", qty = 6 },
    })
    killQuest(10265, "bocklinsanctum", {
        { monster = "Thronekeeper", item = "Thronekeeper Defeated", qty = 1 },
    })
    print("BocklinSanctum: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
