--- name: Bone Towers
--- keywords: story, throne of darkness, bone towers, towersilver, towergold, ramskull

-- Bone Towers (member), ported from CoreToD.BoneTowerAll.
-- Quests 4996-5022 clear the Silver and Gold bone towers
-- for Chef Ramskull.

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
        error("BoneTowers: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("BoneTowers: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("BoneTowers: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("BoneTowers: " .. tostring(err), 0) end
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
            error("BoneTowers: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("BoneTowers: quest " .. id .. " " .. tostring(err), 0)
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
            error("BoneTowers: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5022) then
        print("BoneTowers: already complete")
        return
    end
    if not engine.player.upgraded then
        print("BoneTowers: member only, skipped")
        return
    end

    killQuest(4996, "towersilver", {
        { monster = "Flying Spyball", item = "Sp-eye Camera", qty = 6 },
    })
    killQuest(4997, "towersilver", {
        { monster = "Fallen Emperor Statue", item = "Cracked Stone Heart", qty = 2 },
    })
    killQuest(4999, "towersilver", {
        { monster = "Undead Guard", item = "Undead Guard Slain", qty = 3 },
        { monster = "Undead Knight", item = "Undead Knight Slain", qty = 3 },
    })
    killQuest(4998, "towersilver", {
        { monster = "Fallen Deathknight", item = "Fallen Deathknight Slain", qty = 3 },
        { monster = "Undead Warrior", item = "Undead Warrior Slain", qty = 3 },
    })
    killQuest(5000, "towersilver", {
        { monster = "Flying Spyball", item = "Sp-Eye Camera", qty = 1 },
        { monster = "Fallen Deathknight", item = "Deathknight's Axe", qty = 1 },
        { monster = "Undead Warrior", item = "Warrior's Shield", qty = 1 },
        { monster = "Undead Knight", item = "Knight's Helm", qty = 1 },
        { monster = "Undead Guard", item = "Guard's Skull", qty = 1 },
    })
    mapItemQuest(5001, "towersilver", { 4368, 4369, 4370, 4371, 4372 })
    mapItemQuest(5002, "towersilver", { 4373 })
    killQuest(5003, "towersilver", {
        { monster = "Bloody Scary", item = "Bloody Scary Exorcised", qty = 1 },
    })
    killQuest(5004, "towersilver", {
        { monster = "Bone Creeper", item = "Creeper Crushed", qty = 8 },
    })
    killQuest(5005, "towersilver", {
        { monster = "Ghoul", item = "Skeleton Key", qty = 5 },
    })
    mapItemQuest(5006, "towersilver", { 4374 })
    killQuest(5007, "towersilver", {
        { monster = "Undead Golden Knight", item = "Undead Golden Knight Slain", qty = 4 },
    })
    killQuest(5008, "towersilver", {
        { monster = "Flester The Silver", item = "Flester Slain", qty = 1 },
    })
    killQuest(5009, "towersilver", {
        { monster = "Fallen Deathknight", item = "Chef Ramskull's Apron", qty = 1 },
        { monster = "Undead Knight", item = "Chef Ramskull's Hat", qty = 1 },
        { monster = "Undead Warrior", item = "Chef Ramskull's Cookbook", qty = 1 },
        { monster = "Ghoul", item = "Chef Ramskull's Spatula", qty = 1 },
        { monster = "Undead Guard", item = "Chef Ramskull's Skillet", qty = 1 },
    })
    killQuest(5010, "towersilver", {
        { monster = "Bloody Scary", item = "Bloody Scary Mix", qty = 1 },
    })
    killQuest(5011, "towergold", {
        { monster = "Grim Souldier", item = "Grim Souldiers Slain", qty = 3 },
    })
    killQuest(5012, "towergold", {
        { monster = "Undead Golden Knight", item = "Undead Gold Card", qty = 4 },
    })
    mapItemQuest(5013, "towergold", { 4375 }, {
        { monster = "Skullspider", item = "Pot Smashed", qty = 5 },
    })
    killQuest(5014, "towergold", {
        { monster = "Vampire Bat", item = "Vampire Bat Staked", qty = 6 },
    })
    killQuest(5015, "towergold", {
        { monster = "Webbed Ghoul", item = "Ghoul Freed", qty = 4 },
    })
    killQuest(5016, "towergold", {
        { monster = "Bone Widow", item = "Bone Widow Squashed", qty = 1 },
    })
    killQuest(5017, "towergold", {
        { monster = "Book Maggot", item = "Cookbook Pages", qty = 8 },
    })
    mapItemQuest(5018, "towergold", { 4376 }, {
        { monster = "Bone Creeper", item = "Creeper Acid", qty = 6 },
    })
    mapItemQuest(5019, "towergold", { 4377 })
    killQuest(5020, "towergold", {
        { monster = "Undead Knight", item = "Undead Knight Noogied", qty = 3 },
        { monster = "Undead Guard", item = "Undead Guard Swirlied", qty = 3 },
    })
    killQuest(5021, "towergold", {
        { monster = "Fallen Emperor Statue", item = "Statue Crumbled", qty = 2 },
    })
    killQuest(5022, "towergold", {
        { monster = "Yurrod the Gold", item = "Yurrod Slain", qty = 1 },
    })
    print("BoneTowers: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
