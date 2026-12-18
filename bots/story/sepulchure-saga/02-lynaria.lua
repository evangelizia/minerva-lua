--- name: Lynaria (Sepulchure)
--- keywords: story, sepulchure saga, lynaria, scarsgarde, alden choice

-- Lynaria, ported from CoreSepulchure.Lynaria. Quests
-- 6343-6353 (chain slot 271) in scarsgarde, the Lynaria path:
-- the same beats as Alden (01) under their own quest ids.
-- Not the Bocklin Lynaria saga (bots/story/lynaria). Fights
-- with the equipped class; Skua's Farm/Solo class swaps are
-- not ported, so bring a solo-capable class for the Garde
-- Captain.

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
        error("SepulchureLynaria: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("SepulchureLynaria: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("SepulchureLynaria: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("SepulchureLynaria: " .. tostring(err), 0) end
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
            error("SepulchureLynaria: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("SepulchureLynaria: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(6353) then
        print("SepulchureLynaria: already complete")
        return
    end

    mapItemQuest(6343, "scarsgarde", { 5861 })
    mapItemQuest(6344, "scarsgarde", { 5864 }, {
        { monster = "VenomWing", item = "VenomWing Slain", qty = 6 },
    })
    killQuest(6345, "scarsgarde", {
        { monster = "Garde Grif", item = "Garde Grif Slain", qty = 7 },
    })
    mapItemQuest(6346, "scarsgarde", { 5865 }, {
        { monster = "Tree", item = "Tree Branch Obtained", qty = 10 },
    })
    killQuest(6347, "scarsgarde", {
        { monster = "Garde Watch", item = "Watch Slain", qty = 5 },
        { monster = "Garde Pikeman", item = "Pike Slain", qty = 5 },
    })
    killQuest(6348, "scarsgarde", {
        { monster = "Garde Watch", item = "Watch Hood", qty = 1 },
        { monster = "Garde Watch", item = "Watch Scarf", qty = 1 },
        { monster = "Garde Watch", item = "Watch Tunic", qty = 1 },
        { monster = "Garde Watch", item = "Watch Leggings", qty = 1 },
        { monster = "Garde Watch", item = "Watch Boots", qty = 1 },
        { monster = "Garde Watch", item = "Watch Dagger", qty = 1 },
        { monster = "Garde Watch", item = "Watch Badge", qty = 1 },
    })
    -- r35 is required for Passcode A; all three passcodes drop there.
    mapItemQuest(6349, "scarsgarde", { 5866, 5867 }, {
        { cell = "r35", pad = "Left", monster = "Garde Knight", item = "Passcode A", qty = 1 },
        { cell = "r35", pad = "Left", monster = "Garde Knight", item = "Passcode C", qty = 1 },
        { cell = "r35", pad = "Left", monster = "Garde Pikeman", item = "Passcode B", qty = 1 },
    })
    mapItemQuest(6350, "scarsgarde", { 5868, 5869 })
    killQuest(6351, "scarsgarde", {
        { monster = "Garde Knight", item = "Knight Slain", qty = 10 },
        { monster = "Garde Pikeman", item = "Pike Slain", qty = 5 },
    })
    killQuest(6352, "scarsgarde", {
        { monster = "Garde Captain", item = "Keep Secured", qty = 1 },
    })
    killQuest(6353, "scarsgarde", {
        { monster = "Garde Knight", item = "Knight Slain", qty = 3 },
        { monster = "Garde Watch", item = "Watch Slain", qty = 3 },
        { monster = "Garde Pikeman", item = "Pike Slain", qty = 3 },
    })
    print("SepulchureLynaria: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
