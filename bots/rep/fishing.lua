--- name: Fishing REP
--- keywords: fishing, rep, reputation, rank, dynamite, greenguardwest

-- Fishing reputation farm, a port of CoreFarms.FishingREP's dynamite method:
-- hunt Fishing Dynamite from Slimes in greenguardwest, then stand in the
-- fishing map casting it until the faction reaches the rank. A cast is three
-- packets the engine does not model (FishCast is answered with castWait,
-- which carries the catch timer and the Derp Moosefish flag, and getFish is
-- answered with CatchResult), so the answers come back through bot.packet(),
-- like the alchemy table in bots/rep/alchemy.

-- Skua sends FishCast and getFish with room 1; engine.send addresses the
-- current area instead (the same trade the alchemy crafting packets make).
-- Skua's TrashCan(bait/dynamite) cleanup and its Derp Moosefish hunt are not
-- ported: leftover dynamite just stays in the bag, and a derp cast still
-- answers getFish with its flag so the reply matches the cast.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local FACTION = "Fishing"
local DYNAMITE = "Fishing Dynamite"
local RESTOCK_QTY = 50
local MAX_CASTS = 20000
local ANSWER_MS = 10000
local DEFAULT_WAIT_MS = 3500

local function rank()
    return bot.faction(FACTION).rank or 0
end

local function restock()
    if bot.inventory.count(DYNAMITE) >= RESTOCK_QTY then return true end
    -- Favor for Faith (1682) is the quest Skua registers while farming
    -- dynamite; take it when it is still open so its drops can land. The
    -- wiki documents dynamite only as that quest's x2 reward (the Dynamite
    -- Shop sells no consumable), so this Slime hunt rests on Skua's
    -- registered-quest drop; a first live run confirms the pickup.
    Shared.acceptQuest(1682, { skip_once = true })
    local ok, err = Shared.huntItem("greenguardwest", {
        item = DYNAMITE, qty = RESTOCK_QTY, monster = "Slime",
        cell = "West4", pad = "Right",
    }, { timeout = false })
    if not ok then return false, err end
    return true
end

local function bodyNumber(body, name)
    local value = tostring(body or ""):match('"' .. name .. '"%s*:%s*(%d+)')
    return tonumber(value)
end

local function bodyFlag(body, name)
    return tostring(body or ""):find('"' .. name .. '"%s*:%s*true') ~= nil
end

-- One cast: pitch the dynamite, wait out the server's own timer, then pull
-- the fish in. Answers false with a reason when either reply never lands.
local function castOnce()
    bot.wait(1000)
    local after = bot.packetSeq()
    engine.send("FishCast", "Dynamite", 30)
    local waitPacket, waitErr = bot.packet("castWait", ANSWER_MS, after)
    if not waitPacket then return false, waitErr end
    local timer = bodyNumber(waitPacket.body, "wait") or DEFAULT_WAIT_MS
    local derp = bodyFlag(waitPacket.body, "derp")
    bot.wait(timer)
    after = bot.packetSeq()
    engine.send("getFish", tostring(derp))
    local caught, catchErr = bot.packet("CatchResult", ANSWER_MS, after)
    if not caught then return false, catchErr end
    return true
end

function M.main(targetRank)
    local target = targetRank or 10
    if rank() >= target then
        print("Fishing REP: already rank " .. target)
        return true
    end
    local casts = 0
    while rank() < target do
        local stocked, stockErr = restock()
        if not stocked then
            print("Fishing REP: dynamite restock failed: " .. tostring(stockErr))
            return false
        end
        local arrived = bot.travel("fishing", "Enter", "Left")
        if arrived == false then
            print("Fishing REP: could not reach the fishing map")
            return false
        end
        bot.checkpoint()
        while rank() < target and bot.inventory.count(DYNAMITE) > 0 do
            if casts >= MAX_CASTS then
                bot.checkpoint(nil)
                print("Fishing REP: stopped after " .. casts .. " casts at rank "
                    .. rank())
                return false
            end
            local cast, castErr = castOnce()
            casts = casts + 1
            if not cast then
                print("Fishing REP: cast " .. casts .. " failed: "
                    .. tostring(castErr))
                bot.wait(1000)
            end
        end
        bot.checkpoint(nil)
        local now = bot.faction(FACTION)
        print("Fishing REP: rank " .. now.rank .. ", rep " .. now.rep
            .. ", " .. now.remaining .. " to next (" .. casts .. " casts)")
    end
    print("Fishing REP: rank " .. target .. " reached")
    return true
end

if IS_MAIN then
    M.main()
end

return M
