--- name: Yasaris
--- keywords: story, throne of darkness, yasaris, serepthys, ptahmun

-- Yasaris, ported from CoreToD.Yasaris.
-- Quests 5213-5243 attune the four guardians of Yasaris
-- and battle Serepthys.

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
        error("Yasaris: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Yasaris: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Yasaris: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("Yasaris: " .. tostring(err), 0) end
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
            error("Yasaris: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Yasaris: quest " .. id .. " " .. tostring(err), 0)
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
            error("Yasaris: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5239) then
        print("Yasaris: already complete")
        return
    end

    mapItemQuest(5213, "yasaris", { 4590 })
    mapItemQuest(5214, "yasaris", { 4576 })
    killQuest(5215, "yasaris", {
        { monster = "Vortex Hawk", item = "Secrets and Whispers", qty = 5 },
    })
    killQuest(5216, "yasaris", {
        { monster = "Sacred Serpent", item = "Sacred Venom", qty = 6 },
    })
    mapItemQuest(5217, "yasaris", { 4577 })
    mapItemQuest(5218, "yasaris", { 4578 })
    mapItemQuest(5219, "yasaris", { 4579 })
    mapItemQuest(5220, "yasaris", { 4591 })
    killQuest(5221, "yasaris", {
        { monster = "Avatar of Anubyx", item = "Baboon, Jackal", qty = 1 },
        { monster = "Inverted Avatar", item = "Falcon, Human", qty = 1 },
    })
    mapItemQuest(5222, "yasaris", { 4580 })
    mapItemQuest(5223, "yasaris", { 4581 })
    killQuest(5224, "yasaris", {
        { monster = "Avatar of Anubyx", item = "Energy Vessel", qty = 1 },
        { monster = "Negastri Hound", item = "Tesseract Energy", qty = 5 },
    })
    mapItemQuest(5225, "yasaris", { 4582 })
    mapItemQuest(5226, "yasaris", { 4583 })
    mapItemQuest(5227, "yasaris", { 4592 })
    killQuest(5228, "yasaris", {
        { monster = "Dimensional Crystal", item = "Dimensional Crystals", qty = 7 },
    })
    mapItemQuest(5229, "yasaris", { 4584 })
    mapItemQuest(5230, "yasaris", { 4585 }, {
        { monster = "Tesseract Sprite", item = "Tesseract Energy", qty = 8 },
    })
    mapItemQuest(5231, "yasaris", { 4593 })
    killQuest(5232, "yasaris", {
        { monster = "Dimensional Crystal", item = "Dimensional Crystals", qty = 7 },
    })
    mapItemQuest(5233, "yasaris", { 4586, 4595 })
    mapItemQuest(5234, "yasaris", { 4594 })
    mapItemQuest(5235, "yasaris", { 4587 }, {
        { monster = "Avatar of Serepthys", item = "Gem of Serepthys", qty = 4 },
    })
    mapItemQuest(5236, "yasaris", { 4588 })
    killQuest(5237, "yasaris", {
        { monster = "Spirit of Ptahmun", item = "Spirit Sight", qty = 8 },
    })
    mapItemQuest(5238, "yasaris", { 4589 })
    killQuest(5239, "yasaris", {
        { monster = "Serepthys", item = "Serepthys Defeated", qty = 1 },
    })
    offeringQuest(5240)
    offeringQuest(5241)
    offeringQuest(5242)
    offeringQuest(5243)
    print("Yasaris: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
