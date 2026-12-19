--- name: ShadowBattleon Leveling
--- keywords: shadowbattleon leveling, shadow battleon, leveling, level, xp, exp, army, r11
--- input[Target level]: number, 100

-- ShadowBattleon leveling, ported from Army/Farm/ArmyLeveling.cs:
-- pull the whole r11 cell in shadowbattleon and kill everything
-- until the target level. The prerequisite quests (9422-9425,
-- gate for the cell) run through the Shadow Battleon story
-- chapter when they are not done yet. Skua's army sync files and
-- the whitemap rejoin that picks a shared room are replaced by
-- the Lua party flow: follower and quest accounts mirror the
-- host into r11 and fight alongside while the fight session is
-- open, the way bots/farm/rank-up-class runs. AggroMonsters is
-- the host client's COMBAT-tab setting in Skua; here the loop
-- calls the client's aggroAllMon on the host (the lib/gbot
-- shortcut) and just kills cell targets headless. Skua's
-- RegisterQuests(9421, 9422, 9426) paid incidental drops only
-- (the Whisper farm registers 9421/9422 itself) and is not
-- ported. Fights use the equipped class, as Skua disables class
-- swaps for this farm; bringing an AoE-capable class is on the
-- player.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local ShadowBattleon = require("bots.story.shadow-of-doom.01-shadow-battleon")

local MAX_LEVEL = 100
local MAP = "shadowbattleon"
local CELL = "r11"
local PAD = "Left"
local PREREQ_FINAL = 9425
local KILL_TIMEOUT = 120000

local aggroAt = 0

local function playerLevel()
    return tonumber(bot.player.level) or 0
end

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function prereqs()
    if Shared.chainCompleted(bot.quest(PREREQ_FINAL)) then return true end
    print("ShadowBattleonLeveling: running prerequisite quests 9422-9425")
    local called, result, err = pcall(ShadowBattleon.main)
    if not called then
        return false, "prerequisite quests: " .. tostring(result)
    end
    if result == false then
        return false, "prerequisite quests: " .. tostring(err)
    end
    return true
end

local function aggroAll()
    local now = engine.now()
    if now - aggroAt < 1500 then return end
    aggroAt = now
    if bot.isHost() then
        pcall(engine.call, "call", "world.aggroAllMon", {})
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
    local ok, err = prereqs()
    if not ok then
        print("ShadowBattleonLeveling: " .. tostring(err))
        return false
    end
    print("ShadowBattleonLeveling: farming to level " .. target
        .. " (currently " .. playerLevel() .. ") in " .. MAP .. " " .. CELL)
    local session = bot.party.fightStart()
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
            { timeout = KILL_TIMEOUT })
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
