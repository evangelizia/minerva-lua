--- name: 4th-Dimensional Pyramid
--- keywords: story, throne of darkness, fourth dimensional pyramid, fourdpyramid, sekt

-- Fourth-Dimensional Pyramid, ported from CoreToD.FourthDimensionalPyramid.
-- Quests 5189-5212 pull levers and place gems through the
-- 4D pyramid to the Hero's Doom.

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
        error("FourthDimensional: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("FourthDimensional: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("FourthDimensional: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("FourthDimensional: " .. tostring(err), 0) end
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
            error("FourthDimensional: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("FourthDimensional: quest " .. id .. " " .. tostring(err), 0)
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
            error("FourthDimensional: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5212) then
        print("FourthDimensional: already complete")
        return
    end

    killQuest(5189, "fourdpyramid", {
        { monster = "Sekt", item = "Eye of the Old Gods", qty = 1 },
    })
    killQuest(5190, "fourdpyramid", {
        { monster = "Negastri Hound", item = "Negastri Hound Defeated", qty = 4 },
    })
    mapItemQuest(5191, "fourdpyramid", { 4556 })
    mapItemQuest(5192, "fourdpyramid", { 4557 }, {
        { monster = "Sekt's Mummy", item = "Mummy Grease", qty = 1 },
    })
    mapItemQuest(5193, "fourdpyramid", { 4558 })
    killQuest(5194, "fourdpyramid", {
        { monster = "Nega Mummy", item = "A Foot of Strong Gauze", qty = 20 },
    })
    mapItemQuest(5195, "fourdpyramid", { 4559 })
    mapItemQuest(5196, "fourdpyramid", { 4560 }, {
        { monster = "Nega Mummy", item = "Canopic Jar", qty = 1 },
        { monster = "Guardian of Anubyx", item = "Tesseract Energy", qty = 5 },
    })
    mapItemQuest(5197, "fourdpyramid", { 4561 })
    killQuest(5198, "fourdpyramid", {
        { item = "White Gem", qty = 2 },
        { item = "Black Gem", qty = 2 },
    })
    mapItemQuest(5199, "fourdpyramid", { 4562, 4564 })
    killQuest(5200, "fourdpyramid", {
        { monster = "Nega Mummy", item = "Canopic Jar", qty = 5 },
    })
    killQuest(5201, "fourdpyramid", {
        { monster = "Guardian of Anubyx", item = "Tesseract Energy", qty = 10 },
    })
    mapItemQuest(5202, "fourdpyramid", { 4565 })
    mapItemQuest(5203, "fourdpyramid", { 4566 })
    mapItemQuest(5204, "fourdpyramid", { 4567 })
    mapItemQuest(5205, "fourdpyramid", { 4568 }, {
        { monster = "Tesseract Sprite", item = "Tesseract Sprites", qty = 8 },
    })
    mapItemQuest(5206, "fourdpyramid", { 4569 })
    mapItemQuest(5207, "fourdpyramid", { 4570 }, {
        { monster = "Tesseract Goblin", item = "Goblin Tools", qty = 4 },
    })
    killQuest(5208, "fourdpyramid", {
        { item = "Black Gem", qty = 3 },
        { item = "White Gem", qty = 1 },
    })
    mapItemQuest(5209, "fourdpyramid", { 4571, 4572 })
    mapItemQuest(5210, "fourdpyramid", { 4573 })
    killQuest(5211, "fourdpyramid", {
        { monster = "Black Plague", item = "Black Plague Defeated", qty = 1 },
    })
    mapItemQuest(5212, "fourdpyramid", { 4574 })
    print("FourthDimensional: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
