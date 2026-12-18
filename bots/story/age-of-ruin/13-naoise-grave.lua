--- name: Naoise Grave
--- keywords: story, age of ruin, naoise grave, naoisegrave, volgritian

-- Naoise Grave, ported from CoreAOR.NaoiseGrave.
-- Quests 9768-9777 brace against the cold at Naoise Grave
-- and seal Volgritian.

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
        error("NaoiseGrave: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("NaoiseGrave: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("NaoiseGrave: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("NaoiseGrave: " .. tostring(err), 0) end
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
            error("NaoiseGrave: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("NaoiseGrave: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9777) then
        print("NaoiseGrave: already complete")
        return
    end

    mapItemQuest(9768, "naoisegrave", { 13296 }, {
        { monster = "Bananach Raven", item = "Corvus Feather", qty = 10 },
    })
    mapItemQuest(9769, "naoisegrave", { 13297 }, {
        { monster = "Energy Elemental", item = "Overdriven Electron", qty = 10 },
    })
    mapItemQuest(9774, "naoisegrave", { 13298, 13299 })
    mapItemQuest(9770, "naoisegrave", { 13300 }, {
        { monster = "Energy Elemental", item = "Frozen Lightning", qty = 6 },
        { monster = "Bananach Raven", item = "Warm Raven Tear", qty = 10 },
    })
    killQuest(9771, "naoisegrave", {
        { monster = "Ice Guardian", item = "Guardian Quelled", qty = 15 },
    })
    killQuest(9772, "naoisegrave", {
        { monster = "Bone Dragonling", item = "Dragonling's Nametag", qty = 15 },
    })
    mapItemQuest(9773, "naoisegrave", { 13301 }, {
        { monster = "Warden Iseul", item = "Iseul's Mask", qty = 1 },
    })
    killQuest(9775, "naoisegrave", {
        { monster = "Ice Guardian", item = "Clear Ice Shard", qty = 5 },
    })
    killQuest(9776, "naoisegrave", {
        { monster = "Bone Dragonling", item = "Dragonling's Milk Tooth", qty = 200 },
    })
    killQuest(9777, "naoisegrave", {
        { monster = "Volgritian", item = "Volgritian Quelled", qty = 1 },
    })
    print("NaoiseGrave: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
