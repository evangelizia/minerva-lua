--- name: Magnum Opus
--- keywords: story, age of ruin, magnum opus, magnumopus, flame of the beyond

-- Magnum Opus, ported from CoreAOR.MagnumOpus.
-- Quest 10703 finds the Black Mage, then 10704 faces the Flame
-- of the Beyond in magnumopus r2. The boss periodically marks a
-- zone unsafe (the event packet's zoneSet); stand in the other
-- zone's box while fighting, as Skua's handler does. Fights with
-- the equipped class; Skua's Boss/Solo class swaps are not ported.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local BOSS_DROP = "Flame of the Beyond Defeated"
local ZONES = {
    A = { minX = 550, maxX = 678, minY = 339, maxY = 465 },
    B = { minX = 211, maxX = 426, minY = 359, maxY = 445 },
}

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("MagnumOpus: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("MagnumOpus: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("MagnumOpus: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("MagnumOpus: " .. tostring(err), 0) end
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
            error("MagnumOpus: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("MagnumOpus: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function inBox(zone)
    local box = ZONES[zone]
    local x, y = bot.player.x, bot.player.y
    if not box or x == nil or y == nil then return false end
    return x >= box.minX and x <= box.maxX and y >= box.minY and y <= box.maxY
end

local function latestZone()
    local packets = bot.packets(0)
    for index = #packets, 1, -1 do
        local packet = packets[index]
        if tostring(packet.cmd):lower() == "event" then
            local zone = tostring(packet.body or ""):match('"zoneSet"%s*:%s*"([ABab])"')
            if zone then return zone:upper() end
        end
    end
    return nil
end

local function walkSpeed()
    if type(bot.walkSpeed) == "function" then
        local ok, speed = pcall(bot.walkSpeed)
        if ok and type(speed) == "number" and speed > 0 then return speed end
    end
    if type(engine.cellSpeed) == "function" then
        local ok, speed = pcall(engine.cellSpeed)
        if ok and type(speed) == "number" and speed > 0 then return speed end
    end
    return 8
end

local function flameBoss()
    local arrived = bot.travel("magnumopus", "r2", "bottom")
    if arrived == false then
        error("MagnumOpus: could not reach magnumopus r2", 0)
    end
    bot.checkpoint()
    bot.drop.add(BOSS_DROP)
    local guard = {
        when = function()
            if bot.inventory.count(BOSS_DROP) >= 1 then return nil end
            local zone = latestZone()
            if zone and not inBox(zone) then return zone end
            return nil
        end,
        resolve = function()
            local zone = latestZone()
            local box = ZONES[zone or ""]
            if box then
                engine.send("mv", math.random(box.minX, box.maxX),
                    math.random(box.minY, box.maxY), walkSpeed())
            end
        end,
    }
    while bot.inventory.count(BOSS_DROP) < 1 do
        local result = bot.kill(function() return true end,
            { timeout = 600000, blockers = { guard } })
        bot.drop.pickup({ BOSS_DROP })
        if result ~= "killed" then bot.wait(500) end
        if bot.cell() ~= "r2" then
            bot.travel("magnumopus", "r2", "bottom")
            bot.checkpoint()
        end
    end
    bot.checkpoint(nil)
end

local function run()
    if completedBefore(10704) then
        print("MagnumOpus: already complete")
        return
    end

    mapItemQuest(10703, "magnumopus", { 15703 })

    if not completedBefore(10704) then
        local q = accept(10704)
        if q then
            flameBoss()
            turnIn(q)
        end
    end

    print("MagnumOpus: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
