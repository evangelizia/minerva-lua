--- name: Castle of Bones
--- keywords: story, throne of darkness, castle of bones, vaden

-- Castle of Bones, ported from CoreToD.CastleofBones.
-- Quests 4968-4992 fight through Vaden's castle to defeat
-- the Deathknight himself.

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
        error("CastleOfBones: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("CastleOfBones: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("CastleOfBones: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("CastleOfBones: " .. tostring(err), 0) end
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
            error("CastleOfBones: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("CastleOfBones: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end



local function run()
    if completedBefore(4992) then
        print("CastleOfBones: already complete")
        return
    end

    killQuest(4968, "bonecastle", {
        { monster = "Undead Guard", item = "Skeleton Key", qty = 1 },
    })
    killQuest(4969, "bonecastle", {
        { monster = "Undead Guard", item = "Guard Slain", qty = 2 },
    })
    killQuest(4970, "bonecastle", {
        { monster = "Undead Knight", item = "Foyer Destroyed", qty = 3 },
    })
    killQuest(4971, "bonecastle", {
        { monster = "Fallen Deathknight", item = "Deathknight Fallen", qty = 8 },
    })
    mapItemQuest(4972, "bonecastle", { 4342 }, {
        { monster = "Fallen Deathknight", item = "Necrogem", qty = 3 },
    })
    killQuest(4973, "bonecastle", {
        { monster = "Undead Waiter", item = "Undead Waiter Slain", qty = 6 },
    })
    mapItemQuest(4974, "bonecastle", { 4343, 4344, 4345 }, {
        { monster = "Undead Knight", item = "Knight's Fork", qty = 1 },
    })
    killQuest(4975, "bonecastle", {
        { monster = "Ghoul", item = "Ghoul Ash", qty = 6 },
    })
    killQuest(4976, "bonecastle", {
        { monster = "The Butcher", item = "Butcher Carved", qty = 1 },
    })
    killQuest(4977, "bonecastle", {
        { monster = "Skeletal Warrior", item = "Undead Slain", qty = 10 },
    })
    mapItemQuest(4978, "bonecastle", { 4346, 4347, 4348 }, {
        { monster = "Skeletal Warrior", item = "Warrior's Screwdriver", qty = 1 },
    })
    mapItemQuest(4979, "bonecastle", { 4349, 4350, 4351 }, {
        { monster = "Skeletal Warrior", item = "Warrior's Dusting Rag", qty = 1 },
    })
    mapItemQuest(4980, "bonecastle", { 4354, 4355 }, {
        { monster = "Grateful Undead", item = "Song Request Ticket", qty = 5 },
        { monster = "That 70's Zombie", item = "Sweet Dancing Shoes", qty = 2 },
    })
    killQuest(4981, "bonecastle", {
        { cell = "r8", pad = "Left", monster = "Skeletal Warrior",
          item = "Undead Humerus Bones", qty = 5 },
    })
    killQuest(4982, "bonecastle", {
        { cell = "Enter", pad = "Spawn", monster = "Undead Guard",
          item = "Yellow, Green", qty = 1 },
        { cell = "r3", pad = "Bottom", monster = "Undead Knight",
          item = "Red, Red", qty = 1 },
        { cell = "r8", pad = "Left", monster = "Skeletal Warrior",
          item = "Blue, Green, Red", qty = 1 },
    })
    mapItemQuest(4983, "bonecastle", { 4352 })
    mapItemQuest(4984, "bonecastle", { 4353 })
    killQuest(4985, "bonecastle", {
        { monster = "Turtle", item = "Turtles Battled", qty = 6 },
    })
    killQuest(4986, "bonecastle", {
        { monster = "Turtle", item = "Dali's Bo", qty = 1 },
        { monster = "Turtle", item = "Basquiat's Sai", qty = 2 },
        { monster = "Turtle", item = "Warhol's Nunchaku", qty = 1 },
        { monster = "Turtle", item = "Picasso's Katanas", qty = 2 },
    })
    killQuest(4987, "bonecastle", {
        { monster = "Snuggles, Torturer", item = "Snuggles Defeated", qty = 1 },
    })
    killQuest(4988, "bonecastle", {
        { monster = "Jon Bones", item = "Jon Bones' Cape", qty = 1 },
        { monster = "Oberon Marrowtell", item = "Oberon Marrowtell's Armor", qty = 1 },
        { monster = "Baskerville", item = "Baskerville's Helmet", qty = 1 },
        { monster = "Knight of Lichens", item = "Knight of Lichens' Lance", qty = 1 },
    })
    killQuest(4989, "bonecastle", {
        { monster = "Rot Tin Tin", item = "Rot Tin Tin Slain", qty = 1 },
    })
    killQuest(4990, "bonecastle", {
        { monster = "Undead Golden Knight", item = "Vaden's Gold", qty = 50 },
        { monster = "Undead Golden Knight", item = "Gold Skull", qty = 10 },
        { monster = "Undead Golden Knight", item = "Crystal Skull", qty = 1 },
    })
    killQuest(4991, "bonecastle", {
        { monster = "Undead Knight", item = "Knight Defeated", qty = 5 },
        { monster = "Skeletal Warrior", item = "Warrior Defeated", qty = 5 },
    })
    killQuest(4992, "bonecastle", {
        { monster = "Vaden", item = "Vaden's Arm", qty = 1 },
    })
    print("CastleOfBones: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
