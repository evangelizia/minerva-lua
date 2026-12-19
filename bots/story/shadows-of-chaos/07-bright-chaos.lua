--- name: BrightChaos
--- keywords: story, shadows of chaos, brightchaos, bright chaos, blight, shadowbeast, hidden monster

-- BrightChaos, ported from CoreSoC.BrightChaos.
-- Quests 7740-7750 in brightchaos, burning out the blight.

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
        error("BrightChaos: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("BrightChaos: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("BrightChaos: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("BrightChaos: " .. tostring(err), 0) end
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
            error("BrightChaos: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("BrightChaos: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(7750) then
        print("BrightChaos: already complete")
        return
    end

    killQuest(7740, "brightchaos", {
        { monster = "Shadowflame Militia", item = "Current Intel", qty = 10 },
    })
    killQuest(7741, "brightchaos", {
        { monster = "Shadowflame Sorcerer", item = "Shadow Wand", qty = 8 },
    })
    killQuest(7742, "brightchaos", {
        { monster = "Shadowflame Militia", item = "Captain's Tags", qty = 5 },
    })
    mapItemQuest(7743, "brightchaos", { 7731 }, {
        { monster = "Shadow Flame", item = "Shadow Flame Slain", qty = 10 },
    })
    mapItemQuest(7744, "brightchaos", { 7732 }, {
        { monster = "Hidden Monster", item = "Hidden Monster Slain", qty = 10 },
    })
    killQuest(7745, "brightchaos", {
        { monster = "Shadow Trap", item = "Trap Vanquished", qty = 5 },
    })
    killQuest(7746, "brightchaos", {
        { monster = "ShadowBeast", item = "Shadow Extracted", qty = 8 },
    })
    mapItemQuest(7747, "brightchaos", { 7733 })
    killQuest(7748, "brightchaos", {
        { monster = "ShadowBeast", item = "Cured Meat", qty = 7 },
    })
    killQuest(7749, "brightchaos", {
        { monster = "Blight", item = "Blight Slain", qty = 1 },
    })
    killQuest(7750, "brightchaos", {
        { monster = "Blight", item = "Blight Subdued", qty = 4 },
    })
    print("BrightChaos: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
