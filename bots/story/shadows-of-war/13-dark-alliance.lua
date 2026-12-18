--- name: Dark Alliance
--- keywords: story, shadows of war, dark alliance, dage, nulgath

-- Dark Alliance, ported from CoreSoW.DarkAlliance.
-- Quests 7446-7460 clear the shadows from Dage's forge and
-- defeat Shadow Nulgath.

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
        error("DarkAlliance: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DarkAlliance: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DarkAlliance: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("DarkAlliance: " .. tostring(err), 0) end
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
            error("DarkAlliance: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DarkAlliance: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end


local function run()
    if completedBefore(7460) then
        print("DarkAlliance: already complete")
        return
    end

    mapItemQuest(7446, "darkalliance", { 7224 }, {
        { monster = "Shadow", item = "Shadow Slain", qty = 8 },
    })
    mapItemQuest(7447, "darkalliance", { 7225 }, {
        { monster = "Shadowblade", item = "Shadow Sword Slain", qty = 7 },
    })
    killQuest(7448, "darkalliance", {
        { monster = "Shadow Void", item = "Harvested Soul", qty = 10 },
    })
    killQuest(7449, "darkalliance", {
        { monster = "Shadow Makai", item = "Makai Stone", qty = 8 },
    })
    killQuest(7450, "darkalliance", {
        { monster = "Shadow Void", item = "Void Armor", qty = 9 },
    })
    mapItemQuest(7451, "darkalliance", { 7226 })
    mapItemQuest(7452, "darkalliance", { 7227 })
    killQuest(7453, "darkalliance", {
        { monster = "Underlava", item = "Underlava Sample", qty = 8 },
    })
    killQuest(7454, "darkalliance", {
        { monster = "Underworld Imp", item = "Sulfur Dust", qty = 7 },
    })
    mapItemQuest(7455, "darkalliance", { 7228 })
    killQuest(7456, "darkalliance", {
        { monster = "Underflame Guardian",
          item = "Underflame Guardian Defeated", qty = 1 },
    })
    mapItemQuest(7457, "darkalliance", { 7229 })
    killQuest(7458, "darkalliance", {
        { monster = "Shadow", item = "Shadow Minion Slain", qty = 10 },
    })
    mapItemQuest(7459, "darkalliance", { 7230 })
    killQuest(7460, "darkalliance", {
        { monster = "ShadowFlame Nulgath", item = "Shadow Nulgath Defeated", qty = 1 },
    })
    print("DarkAlliance: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
