--- name: Sanctuary Aiwass
--- keywords: story, age of ruin, sanctuary aiwass, sanctuaryaiwass, aiwass

-- Sanctuary Aiwass, ported from CoreAOR.SanctuaryAiwass.
-- Quests 10375-10384 run in sanctuaryaiwass, ending at Anima
-- Animus Aiwass. Fights with the equipped class.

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
        error("SanctuaryAiwass: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("SanctuaryAiwass: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("SanctuaryAiwass: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("SanctuaryAiwass: " .. tostring(err), 0) end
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
            error("SanctuaryAiwass: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("SanctuaryAiwass: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(10384) then
        print("SanctuaryAiwass: already complete")
        return
    end

    killQuest(10375, "sanctuaryaiwass", {
        { monster = "Dove", item = "Raw Dove", qty = 12 },
    })
    killQuest(10376, "sanctuaryaiwass", {
        { monster = "Albedo Elemental", item = "Albedo Bracelet", qty = 4 },
    })
    killQuest(10377, "sanctuaryaiwass", {
        { monster = "Albedo Match", item = "Pristine Feather", qty = 18 },
    })

    mapItemQuest(10378, "sanctuaryaiwass", { 14865, 14866 }, {
        { monster = "Leonal", item = "Leonal's Dream", qty = 15 },
    })
    mapItemQuest(10379, "sanctuaryaiwass", { 14867 }, {
        { monster = "Crystal Prima", item = "Salt Sigil", qty = 1 },
    })
    mapItemQuest(10380, "sanctuaryaiwass", { 14868 }, {
        { monster = "Albedo Elemental", item = "Albedo Materia", qty = 1 },
    })

    killQuest(10381, "sanctuaryaiwass", {
        { monster = "Albedo Match", item = "Match's Scar", qty = 5 },
    })

    completeQuest(10382, "sanctuaryaiwass", {
        { monster = "Mercury Prima", item = "Mercury Sigil", qty = 1 },
        { item = "Sulfur Sigil", qty = 1, cell = "r9", pad = "Top" },
    })

    mapItemQuest(10383, "sanctuaryaiwass", { 14869, 14870 })

    killQuest(10384, "sanctuaryaiwass", {
        { monster = "Anima Animus Aiwass", item = "Commune with Aiwass", qty = 1 },
    })

    print("SanctuaryAiwass: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
