--- name: Dream Palace
--- keywords: story, dream palace, dreampalace, zahad, golmoth

-- Dream Palace, ported from Story/DreamPalace.cs. Quests
-- 7869-7874 in the Dream Palace, ending at Zahad. Fights
-- with the equipped class.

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
        error("DreamPalace: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DreamPalace: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DreamPalace: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("DreamPalace: " .. tostring(err), 0) end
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
            error("DreamPalace: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DreamPalace: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(7874) then
        print("DreamPalace: already complete")
        return
    end

    killQuest(7869, "dreampalace", {
        { monster = "Flaming Harpy", item = "Monster Slain", qty = 6 },
        { monster = "Golmoth", item = "Potent Ruby", qty = 1 },
    })
    killQuest(7870, "dreampalace", {
        { monster = "Zelkur", item = "Mystic Sapphire", qty = 1 },
        { monster = "Lotus Spider", item = "Monster Slain", qty = 6 },
    })
    killQuest(7871, "dreampalace", {
        { monster = "Palace Hound", item = "Monster Slain", qty = 6 },
        { monster = "Gazeroth", item = "Living Emerald", qty = 1 },
    })
    killQuest(7872, "dreampalace", {
        { monster = "Zal", item = "Ethereal Diamond", qty = 1 },
        { monster = "Ethereal Harpy", item = "Monster Slain", qty = 6 },
    })
    mapItemQuest(7873, "dreampalace", { 7944 })
    killQuest(7874, "dreampalace", {
        { monster = "Guardian Hound", item = "Monster Slain", qty = 6 },
        { monster = "Zahad", item = "Zahad's Golden Orb", qty = 1 },
    })
    print("DreamPalace: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
