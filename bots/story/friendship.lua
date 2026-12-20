--- name: Friendship Story
--- keywords: story, friendship, battleodium, greyguard, maya, xing, befriend a friend

-- Friendship Story, ported from Story/Friendship.cs. Quests
-- 9099-9106 on slot 503: explore the darkened Battleodium,
-- befriend its people, then carry the same cure to Greenguard.
-- Befriend quests (9102 Maya, 9104 Xing) are the raw packet
-- loop Skua runs: friendshipInfo for the NPC, then
-- friendshipTalk and friendshipChoice 1 until the form temp
-- item lands. Skua joins the -100000 private room for those;
-- the plain map join here is the same isolation once the
-- private-room setting appends its suffix. Packet shapes and
-- turn-in lists verified live against the server.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "Friendship"
local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000
local PACKET_TIMEOUT = 3000
local BEFRIEND_TIMEOUT = 180000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error(LABEL .. ": quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error(LABEL .. ": turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error(LABEL .. ": quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
end

local function huntQuest(id, map, steps)
    completeQuest(id, map, steps)
end

-- A single-monster kill quest: the drop comes from the quest's turn-in
-- definition instead of a hardcoded item name.
local function killQuest(id, map, monster)
    local quest = bot.quest(id)
    local known, why = quest.ensureKnown()
    if not known then
        error(LABEL .. ": quest " .. id .. " did not load: " .. tostring(why), 0)
    end
    local data = quest.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        error(LABEL .. ": quest " .. id .. " has no turn-in requirements", 0)
    end
    local steps = {}
    for _, need in ipairs(needs) do
        steps[#steps + 1] = {
            monster = monster,
            item = need.item,
            qty = need.qty or 1,
        }
    end
    completeQuest(id, map, steps)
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
        local ok, err = Shared.huntItem(map, need, { quest = q })
        if not ok then
            error(LABEL .. ": quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error(LABEL .. ": quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

-- One friendship packet round-trip: send, then wait for its reply
-- packet the way Skua's SendWaitedPacket does. The reply body is
-- not needed here, only that the server answered.
local function sendFriendship(cmd, arg)
    local before = bot.packetSeq()
    if arg ~= nil then
        engine.send(cmd, arg)
    else
        engine.send(cmd)
    end
    return bot.packet(cmd, PACKET_TIMEOUT, before)
end

-- Talk the NPC into friendship: info, talk, choice 1, repeated
-- until the form temp item the quest turns in lands in the bag.
local function befriendQuest(id, map, npc, tempItem)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    bot.travel(map)
    local started = engine.now()
    while bot.inventory.count(tempItem) < 1 do
        if engine.now() - started >= BEFRIEND_TIMEOUT then
            error(LABEL .. ": quest " .. id .. " never formed friendship with "
                .. npc, 0)
        end
        sendFriendship("friendshipInfo", npc)
        sendFriendship("friendshipTalk")
        sendFriendship("friendshipChoice", 1)
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(9106) then
        print(LABEL .. ": already complete")
        return true
    end

    mapItemQuest(9099, "battleodium", { 11202 })
    killQuest(9100, "battleodium", "Diemond")
    mapItemQuest(9101, "battleodium", { 11203 })
    befriendQuest(9102, "battleodium", "Maya", "Friendship Formed")
    mapItemQuest(9103, "greyguard", { 11205 }, {
        { monster = "Gloombloom", item = "Gloomy Monster", qty = 1 },
        { monster = "Carcass Creeper", item = "Shadowy Monster", qty = 1 },
        { monster = "Fearweaver", item = "Dim Monster", qty = 1 },
        { monster = "Darkbark", item = "Dark Monster", qty = 1 },
        { monster = "Twilighteeth", item = "Darker Monster", qty = 1 },
        { monster = "Maulignant", item = "Darkest Monster", qty = 1 },
    })
    befriendQuest(9104, "greyguard", "Xing", "Greyguard Friendship Formed")
    killQuest(9105, "greyguard", "Carcass Creeper")
    killQuest(9106, "greyguard", "Odium")
    print(LABEL .. ": complete")
    return true
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
