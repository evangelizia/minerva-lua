--- name: Midnight Zone
--- keywords: story, age of ruin, midnight zone, midnightzone, sparagmos

-- Midnight Zone, ported from CoreAOR.MidnightZone.
-- Quests 9292-9301 explore the Midnight Zone labs and
-- defeat Sparagmos.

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
        error("MidnightZone: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("MidnightZone: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("MidnightZone: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("MidnightZone: " .. tostring(err), 0) end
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
            error("MidnightZone: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("MidnightZone: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9301) then
        print("MidnightZone: already complete")
        return
    end

    mapItemQuest(9292, "midnightzone", { 11842, 11843, 11844 })
    mapItemQuest(9293, "midnightzone", { 11845 }, {
        { monster = "Polymelia Lamprey", item = "Lamprey Limb", qty = 8 },
    })
    killQuest(9294, "midnightzone", {
        { monster = "Vowed Shadowslayer", item = "Slayer Subdued", qty = 8 },
        { monster = "Vowed Shadowslayer", item = "Key Card", qty = 1 },
    })
    mapItemQuest(9295, "midnightzone", { 11846 }, {
        { monster = "Undead Prisoner", item = "Prisoner Subdued", qty = 10 },
    })
    mapItemQuest(9296, "midnightzone", { 11847 }, {
        { monster = "Undead Prisoner", item = "Bone Sample", qty = 6 },
        { monster = "Vowed Shadowslayer", item = "Slayer's Written Vow", qty = 6 },
    })
    mapItemQuest(9297, "midnightzone", { 11848 }, {
        { monster = "Shadow Viscera", item = "Viscera Sample", qty = 6 },
    })
    killQuest(9298, "midnightzone", {
        { monster = "Venerated Wraith", item = "Wraith Calmed", qty = 9 },
    })
    killQuest(9299, "midnightzone", {
        { monster = "Shadow Viscera", item = "Shadow Captured", qty = 7 },
        { monster = "Venerated Wraith", item = "Wraith Appeased", qty = 7 },
    })
    mapItemQuest(9300, "midnightzone", { 11849, 11850 })
    killQuest(9301, "midnightzone", {
        { monster = "Sparagmos", item = "Sparagmos A.I. Defeated", qty = 1 },
    })
    print("MidnightZone: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
