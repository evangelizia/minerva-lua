--- name: Shifting Pyramid
--- keywords: story, throne of darkness, shifting pyramid, whitehole, infinity codex

-- Shifting Pyramid, ported from CoreToD.ShiftingPyramid.
-- Quests 5166-5187 hunt the Infinity Codex through the
-- White Hole.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local POTION_SHOP = 2467
local POTION_NAME = "Bananach's Last Will"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("ShiftingPyramid: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ShiftingPyramid: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ShiftingPyramid: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("ShiftingPyramid: " .. tostring(err), 0) end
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
            error("ShiftingPyramid: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ShiftingPyramid: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




-- Chain quests whose item arrives on accept (offerings, arena tokens):
-- wait for readiness instead of turning in blind.
local function offeringQuest(id)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= 30000 then
            error("ShiftingPyramid: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5187) then
        print("ShiftingPyramid: already complete")
        return
    end

    killQuest(5166, "whitehole", {
        { cell = "r2", pad = "Left", monster = "Vortex Mage",
          item = "Infinity Text Page", qty = 8 },
    })
    killQuest(5167, "whitehole", {
        { monster = "Vortex Naga", item = "Naga Slain", qty = 3 },
        { monster = "Vortex Hawk", item = "Hawk Slain", qty = 3 },
    })
    killQuest(5168, "whitehole", {
        { monster = "Gate Goblin", item = "Balm Cartouche", qty = 1 },
    })
    killQuest(5169, "whitehole", {
        { monster = "Vortex Walker", item = "Scale Cartouche Fragment", qty = 5 },
    })
    killQuest(5170, "whitehole", {
        { monster = "Dimensional Crystal", item = "Quartz", qty = 3 },
        { monster = "Gate Goblin", item = "Lime", qty = 2 },
        { monster = "Vortex Matter", item = "Natron", qty = 1 },
    })
    mapItemQuest(5171, "whitehole", { 4539 })
    killQuest(5172, "whitehole", {
        { cell = "r3", pad = "Left", monster = "Dimensional Crystal",
          item = "Quartz", qty = 4 },
        { cell = "r6", pad = "Left", monster = "Gate Goblin",
          item = "Lime", qty = 1 },
        { cell = "r10", pad = "Left", monster = "Vortex Matter",
          item = "Ash", qty = 3 },
    })
    mapItemQuest(5173, "whitehole", { 4540, 4542 })
    killQuest(5174, "whitehole", {
        { monster = "Vortex Hawk", item = "Feather of Ma'at", qty = 1 },
    })
    killQuest(5175, "whitehole", {
        { monster = "Hand of Ma'at", item = "Judgement Passed", qty = 1 },
    })
    killQuest(5176, "whitehole", {
        { monster = "Vortex Mage", item = "Scroll Cartouche", qty = 1 },
    })
    mapItemQuest(5177, "whitehole", { 4541 })
    killQuest(5178, "whitehole", {
        { monster = "Vortex Naga", item = "Cartouche Fragment", qty = 6 },
    })
    mapItemQuest(5179, "whitehole", { 4543 })
    killQuest(5180, "whitehole", {
        { monster = "Vortex Crystal", item = "Natron", qty = 5 },
    })
    killQuest(5181, "whitehole", {
        { monster = "Vortex Guardian", item = "Guardian Slain", qty = 1 },
    })
    killQuest(5182, "whitehole", {
        { monster = "Dimensional Crystal", item = "Quartz", qty = 2 },
        { monster = "Gate Goblin", item = "Lime", qty = 4 },
        { monster = "Vortex Matter", item = "Ash", qty = 1 },
    })
    mapItemQuest(5183, "whitehole", { 4544 })
    killQuest(5184, "whitehole", {
        { monster = "Dimensional Crystal", item = "Sun Cartouche", qty = 1 },
        { monster = "Dimensional Crystal", item = "Sky Cartouche", qty = 1 },
        { monster = "Vortex Matter", item = "Star Cartouche", qty = 1 },
        { monster = "Vortex Crystal", item = "Moon Cartouche", qty = 1 },
    })
    mapItemQuest(5185, "whitehole", { 4545 })
    killQuest(5186, "whitehole", {
        { monster = "Mehensi Serpent", item = "Mehen Slain", qty = 1 },
    })
    mapItemQuest(5187, "whitehole", { 4546 })
    print("ShiftingPyramid: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
