--- name: ShadowBattleon Leveling
--- keywords: shadowbattleon leveling, shadow battleon, leveling, level, xp, exp, army, r11
--- input[Target level]: number, 100

-- ShadowBattleon leveling, ported from Army/Farm/ArmyLeveling.cs:
-- pull the whole Enter cell in shadowbattleon and kill everything
-- until the target level (Skua farms r11; this port farms the
-- entry cell, where the medal drops land too). No prerequisite
-- story is needed: unlike r11, the Enter cell is not gated.
-- Skua's army sync files and
-- the whitemap rejoin that picks a shared room are replaced by
-- the Lua party flow: follower and quest accounts mirror the
-- host into Enter and fight alongside while the fight session is
-- open, the way bots/farm/rank-up-class runs. AggroMonsters is
-- the host client's COMBAT-tab setting in Skua; here the loop
-- calls the client's aggroAllMon on the host (the lib/gbot
-- shortcut) and just kills cell targets headless. The first
-- three quests (9421, 9422, 9423) stay accepted during the farm
-- and turn in whenever their incidental drops fill them,
-- the way Skua's RegisterQuests paid drops out; 9423 only opens
-- once a medal turn-in advances their shared chain slot.
-- Fights use the equipped class, as Skua disables class
-- swaps for this farm; bringing an AoE-capable class is on the
-- player.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAX_LEVEL = 100
local MAP = "shadowbattleon"
local CELL = "Enter"
local PAD = "Spawn"
local KILL_TIMEOUT = 120000
local QUEST_CHECK_MS = 1000

local aggroAt = 0

local REGISTERED = { 9421, 9422, 9423 }

-- Keep the first three quests accepted and turn each in as soon
-- as its incidental drops fill it (the medal quests also spend
-- the A Whisper their turn-in pays back). A turn-in's re-accept
-- waits for the next round: accepting in the same tick gets
-- refused ("slow down") and was silently dropped before, which
-- left the tracker empty. A quest still gated by the chain slot
-- is skipped until a medal turn-in opens it.
local function registeredQuests()
    for _, id in ipairs(REGISTERED) do
        local q = bot.quest(id)
        if q.isAccepted() and q.isReady() then
            local turned, err = Shared.turnIn(q, { register_rewards = true })
            if not turned then
                print("ShadowBattleonLeveling: quest " .. id
                    .. " turn-in failed: " .. tostring(err))
            end
        elseif not q.isAccepted() then
            local accepted, err = Shared.acceptQuest(id)
            if not accepted and q.isUnlocked() then
                print("ShadowBattleonLeveling: quest " .. id
                    .. " did not accept: " .. tostring(err))
            end
        end
    end
end

local function playerLevel()
    return tonumber(bot.player.level) or 0
end

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function aggroAll()
    local now = engine.now()
    if now - aggroAt < 1500 then return end
    aggroAt = now
    if bot.isHost() then
        pcall(engine.call, "call", "world.aggroAllMon", {})
    end
end

-- bot.kill keeps picking new monsters until its timeout, so quest upkeep
-- rides the fight's rotation picker instead of waiting for the kill call
-- to return. Turn-ins and re-accepts then keep up while attacking.
local function questRotation()
    local compiled
    local class
    local lastCheck = 0
    return function(skip)
        local now = engine.now()
        if now - lastCheck >= QUEST_CHECK_MS then
            lastCheck = now
            registeredQuests()
        end
        local current = engine.player.class
        if compiled == nil or current ~= class then
            class = current
            compiled = bot.combat.compile(bot.combat.rotation(current))
        end
        return compiled(skip)
    end
end

function M.farm(targetLevel)
    local target = math.min(
        math.max(math.floor(tonumber(targetLevel) or MAX_LEVEL), 1),
        MAX_LEVEL)
    if playerLevel() >= target then
        print("ShadowBattleonLeveling: already level " .. playerLevel()
            .. " (target " .. target .. ")")
        return true
    end
    bot.drop.add("A Whisper")
    registeredQuests()
    print("ShadowBattleonLeveling: farming to level " .. target
        .. " (currently " .. playerLevel() .. ") in " .. MAP .. " " .. CELL)
    local session = bot.party.fightStart()
    local rotation = questRotation()
    local nextReport = engine.now() + 30000
    while playerLevel() < target do
        if not bot.inArea(MAP) or bot.cell() ~= CELL then
            bot.travel(MAP, CELL, PAD)
            bot.checkpoint()
        end
        local now = engine.now()
        if now >= nextReport then
            print("ShadowBattleonLeveling: level " .. playerLevel()
                .. "/" .. target)
            nextReport = now + 30000
        end
        aggroAll()
        local result = bot.kill(function() return true end,
            { timeout = KILL_TIMEOUT, rotation = rotation })
        registeredQuests()
        if result ~= "killed" then bot.wait(500) end
    end
    bot.party.fightFinish(session)
    bot.checkpoint(nil)
    print("ShadowBattleonLeveling: level " .. playerLevel() .. "/"
        .. target .. " reached")
    return true
end

function M.main()
    local target = math.floor(tonumber(input("Target level", "100")) or 100)
    return M.farm(target)
end

if IS_MAIN then
    M.main()
end

return M
