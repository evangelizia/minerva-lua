--- name: BrightShadow
--- keywords: story, shadows of chaos, brightshadow, bright shadow, gravelyn the good

-- BrightShadow, ported from CoreSoC.BrightShadow.
-- Quests 7733-7738 in brightshadow, freeing Gravelyn's mirror
-- realm. Skua passes AutoCompleteQuest=false for 7737; its
-- TryComplete completes the quest anyway once the item lands,
-- so this runs as a normal kill quest.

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
        error("BrightShadow: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("BrightShadow: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("BrightShadow: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("BrightShadow: " .. tostring(err), 0) end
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
            error("BrightShadow: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("BrightShadow: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(7738) then
        print("BrightShadow: already complete")
        return
    end

    killQuest(7733, "brightshadow", {
        { monster = "Brightfall Light", item = "Brightfall Light", qty = 10 },
    })
    killQuest(7734, "brightshadow", {
        { monster = "Brightfall Guard", item = "Invader Slain", qty = 10 },
    })
    killQuest(7735, "brightshadow", {
        { monster = "Brightfall Guard", item = "Throne Room Key", qty = 5 },
    })
    mapItemQuest(7736, "brightshadow", { 7701 })
    killQuest(7737, "brightshadow", {
        { monster = "Gravelyn the Good", item = "Mirror Gravelyn Defeated", qty = 1 },
    })
    killQuest(7738, "brightshadow", {
        { monster = "Brightfall Guard", item = "BrightFall Dark", qty = 10 },
        { monster = "Brightfall Light", item = "BrightFall Light", qty = 5 },
    })
    print("BrightShadow: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
