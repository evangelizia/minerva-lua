--- name: Loughshine
--- keywords: story, age of ruin, loughshine, warden iseul, cailleach

-- Loughshine, ported from CoreAOR.Loughshine.
-- Quests 9755-9764 work through Loughshine to Warden Iseul.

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
        error("Loughshine: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Loughshine: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Loughshine: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Loughshine: " .. tostring(err), 0) end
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
            error("Loughshine: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Loughshine: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9764) then
        print("Loughshine: already complete")
        return
    end

    mapItemQuest(9755, "loughshine", { 13273 }, {
        { monster = "Skye Cailleach", item = "Cailleach's Shockstone", qty = 5 },
    })
    killQuest(9756, "loughshine", {
        { monster = "Scorched Elder Yew", item = "Yew Branch", qty = 10 },
    })
    mapItemQuest(9757, "loughshine", { 13274, 13275 })
    killQuest(9758, "loughshine", {
        { monster = "Skye Cailleach", item = "Cailleach's Twine", qty = 3 },
        { monster = "Scorched Elder Yew", item = "Yew Aril", qty = 3 },
    })
    mapItemQuest(9759, "loughshine", { 13276 })
    killQuest(9760, "loughshine", {
        { monster = "Skye Executor", item = "Executor's Mask", qty = 12 },
    })
    mapItemQuest(9761, "loughshine", { 13277 }, {
        { monster = "Energy Elemental", item = "Electric Plasma", qty = 12 },
    })
    mapItemQuest(9762, "loughshine", { 13278, 13279 })
    mapItemQuest(9763, "loughshine", { 13280 }, {
        { monster = "Skye Executor", item = "Executor's Initials", qty = 8 },
        { monster = "Energy Elemental", item = "Energy Core", qty = 8 },
    })
    killQuest(9764, "loughshine", {
        { monster = "Warden Iseul", item = "Iseul Defeated", qty = 1 },
    })
    print("Loughshine: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
