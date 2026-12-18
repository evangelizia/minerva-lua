--- name: Laser Shark Invasion
--- keywords: story, throne of darkness, laser shark invasion, baconcatlair, cyborg shark

-- Laser Shark Invasion, ported from CoreToD.LaserSharkInvasion.
-- Quests 5111-5131 repel the laser sharks from the
-- Bacon Cat Lair.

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
        error("LaserShark: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("LaserShark: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("LaserShark: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("LaserShark: " .. tostring(err), 0) end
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
            error("LaserShark: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("LaserShark: quest " .. id .. " " .. tostring(err), 0)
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
            error("LaserShark: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5131) then
        print("LaserShark: already complete")
        return
    end

    killQuest(5111, "baconcatlair", {
        { monster = "Cloud Shark", item = "Cloudy Hide", qty = 6 },
    })
    killQuest(5112, "baconcatlair", {
        { monster = "Ice Cream Shark", item = "Moglinberry Ice Cream", qty = 5 },
    })
    mapItemQuest(5113, "baconcatlair", { 4474 }, {
        { monster = "Ice Cream Shark", item = "Big Cherry", qty = 4 },
    })
    if not completedBefore(5114) then
        local q = accept(5114)
        if q then
            local shop = bot.shop(651, "librarium")
            shop:open()
            local bought, buyErr = shop:buy("Really Big Pencil", 1)
            if not bought then
                error("LaserShark: could not buy Really Big Pencil: "
                    .. tostring(buyErr), 0)
            end
            if not Shared.waitFor("Really Big Pencil", 1) then
                error("LaserShark: Really Big Pencil did not arrive", 0)
            end
            turnIn(q)
        end
    end
    killQuest(5115, "baconcatlair", {
        { monster = "Sketchy Shark", item = "Shark Erased", qty = 6 },
    })
    killQuest(5116, "baconcat", {
        { cell = "r12", pad = "Left", item = "Cheat Codes", qty = 4 },
    })
    mapItemQuest(5117, "baconcatlair", { 4476 }, {
        { monster = "8-Bit Shark", item = "Snot Kicked", qty = 6 },
    })
    killQuest(5118, "baconcatlair", {
        { monster = "Cat Clothed Shark", item = "Kittarian Clothes", qty = 6 },
        { item = "Kittarian Spoon", qty = 4 },
        { item = "Kittarian Fork", qty = 4 },
    })
    killQuest(5119, "baconcatlair", {
        { monster = "Cloud Shark", item = "Cloud Shark Farts", qty = 3 },
        { monster = "Ice Cream Shark", item = "Shark Sprinkles", qty = 3 },
        { monster = "Sketchy Shark", item = "College-Ruled Paper", qty = 3 },
        { monster = "8-Bit Shark", item = "Great White DLC", qty = 3 },
        { monster = "Cat Clothed Shark", item = "Kittarian Costumes", qty = 3 },
    })
    killQuest(5120, "baconcatlair", {
        { monster = "Cloud Shark", item = "Shark Teeth", qty = 10 },
    })
    killQuest(5121, "baconcatlair", {
        { monster = "Robo Shark", item = "Shark Legs Smashed", qty = 10 },
    })
    mapItemQuest(5122, "baconcatlair", { 4477 })
    killQuest(5123, "baconcatlair", {
        { monster = "Robo Shark", item = "Walking Shark 2 Destroyed", qty = 4 },
        { monster = "Robo Shark", item = "Walking Shark 1 Destroyed", qty = 4 },
    })
    killQuest(5124, "baconcatlair", {
        { monster = "Robo Shark", item = "Shark Quarters", qty = 7 },
    })
    killQuest(5125, "baconcatlair", {
        { monster = "Shark Invader", item = "Hi Score", qty = 100 },
        { monster = "Shark Invader", item = "BONUS!", qty = 1 },
    })
    mapItemQuest(5126, "baconcatlair", { 4480 }, {
        { monster = "Robo Shark", item = "Honey... PUT BACK", qty = 6 },
    })
    mapItemQuest(5127, "baconcatlair", { 4479 }, {
        { monster = "Party Shark", item = "Party Hat", qty = 3 },
        { monster = "Party Shark", item = "Feather Boa", qty = 3 },
        { item = "Room Cleaned", qty = 3 },
    })
    killQuest(5128, "baconcatlair", {
        { monster = "Laser Remora", item = "Laser Remora Defeated", qty = 10 },
    })
    mapItemQuest(5129, "baconcatlair", { 4478 })
    killQuest(5130, "baconcatlair", {
        { monster = "Cyborg Laser Shark", item = "Great Cyborg Laser Shark Defeated", qty = 1 },
    })
    killQuest(5131, "baconcatlair", {
        { monster = "Robo Shark", item = "Wheel of Bacon Token", qty = 5 },
    })
    print("LaserShark: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
