--- name: Lia Tara Hill
--- keywords: story, age of ruin, lia tara hill, liatarahill, warden illaria

-- Lia Tara Hill, ported from CoreAOR.LiaTaraHill.
-- Quests 9805-9814 thaw Lia Tara Hill and face Warden Illaria.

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
        error("LiaTaraHill: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("LiaTaraHill: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("LiaTaraHill: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("LiaTaraHill: " .. tostring(err), 0) end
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
            error("LiaTaraHill: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("LiaTaraHill: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9814) then
        print("LiaTaraHill: already complete")
        return
    end

    killQuest(9805, "liatarahill", {
        { monster = "Undead Garde", item = "Garde's Heraldry", qty = 15 },
    })
    killQuest(9806, "liatarahill", {
        { monster = "Garde Wraith", item = "Wraith's Bloom", qty = 21 },
    })
    killQuest(9807, "liatarahill", {
        { monster = "Undead Garde", item = "Garde's Sprouts", qty = 6 },
        { monster = "Garde Wraith", item = "Wraith's Breath", qty = 12 },
    })
    mapItemQuest(9808, "liatarahill", { 13364, 13365 })
    killQuest(9809, "liatarahill", {
        { monster = "King Duncan", item = "King Duncan Defeated", qty = 1 },
    })
    mapItemQuest(9810, "liatarahill", { 13368 }, {
        { monster = "Undead Garde", item = "Garde's Bones", qty = 50 },
        { monster = "Garde Wraith", item = "Wraith's Soul", qty = 3 },
    })
    mapItemQuest(9811, "liatarahill", { 13366 }, {
        { monster = "Ice Guardian", item = "Icy Fractal", qty = 3 },
    })
    killQuest(9812, "liatarahill", {
        { monster = "Skye Cailleach", item = "Cailleach's Initials", qty = 18 },
    })
    mapItemQuest(9813, "liatarahill", { 13367 }, {
        { monster = "Ice Guardian", item = "Frozen Blessing", qty = 12 },
        { monster = "Skye Cailleach", item = "Cailleach's Mask", qty = 9 },
    })
    killQuest(9814, "liatarahill", {
        { monster = "Warden Illaria", item = "Illaria Defeated", qty = 1 },
    })
    print("LiaTaraHill: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
