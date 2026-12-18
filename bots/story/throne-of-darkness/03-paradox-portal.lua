--- name: Paradox Portal
--- keywords: story, throne of darkness, paradox portal, portalmaze, xeven, mors temporis

-- Paradox Portal, ported from CoreToD.ParadoxPortal.
-- Quests 5034-5050 chase Twilly through the portals and
-- defeat Mors Temporis.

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
        error("ParadoxPortal: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ParadoxPortal: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ParadoxPortal: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("ParadoxPortal: " .. tostring(err), 0) end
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
            error("ParadoxPortal: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ParadoxPortal: quest " .. id .. " " .. tostring(err), 0)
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
            error("ParadoxPortal: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5050) then
        print("ParadoxPortal: already complete")
        return
    end

    killQuest(5034, "portalmaze", {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 4 },
    })
    killQuest(5035, "portalmaze", {
        { monster = "Heavy Lab Guard", item = "Lab Guard Shut Down", qty = 4 },
    })
    killQuest(5036, "portalmaze", {
        { monster = "Hatchling", item = "Bug Squashed", qty = 6 },
    })
    killQuest(5037, "portalmaze", {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 4 },
    })
    killQuest(5038, "portalmaze", {
        { monster = "Jurassic Monkey", item = "Flux Communicator", qty = 1 },
    })
    killQuest(5039, "portalmaze", {
        { monster = "Lazor Dino", item = "LAZOR Removed", qty = 6 },
    })
    killQuest(5040, "portalmaze", {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 4 },
    })
    mapItemQuest(5041, "portalmaze", { 4408, 4409, 4410 })
    killQuest(5042, "portalmaze", {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 4 },
    })
    killQuest(5043, "portalmaze", {
        { monster = "Bucket Zombie", item = "Zombies Slain", qty = 6 },
    })
    killQuest(5044, "portalmaze", {
        { monster = "Bucket Zombie", item = "Rain Bucket", qty = 1 },
        { monster = "Dancing Zombie", item = "Coral's Sunglasses", qty = 1 },
        { monster = "Tunneling Zombie", item = "Grick's Pickaxe", qty = 1 },
    })
    killQuest(5045, "portalmaze", {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 4 },
    })
    killQuest(5046, "portalmaze", {
        { monster = "Pactagonal Knight", item = "Pactagonal Knight Defeated", qty = 6 },
    })
    killQuest(5047, "portalmaze", {
        { monster = "Time Wraith", item = "Time Wraith Slain", qty = 4 },
    })
    killQuest(5048, "portalmaze", {
        { monster = "ChronoLord", item = "ChronoLords Defeated", qty = 4 },
    })
    killQuest(5049, "portalmaze", {
        { monster = "Vorefax", item = "Vorefax Defeated", qty = 1 },
    })
    killQuest(5050, "portalmaze", {
        { monster = "Mors Temporis", item = "Mors Temporis Defeated", qty = 1 },
    })
    print("ParadoxPortal: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
