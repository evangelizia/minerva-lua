--- name: Seven Circles War XP + Gold
--- keywords: seven, 7, circles, war, gold, xp, exp, experience, farm, max, 100, level, leveling, legion

-- Seven Circles War XP and gold farm: a port of SevenCirclesWarXP+Gold.cs and
-- CoreFarms.SevenCirclesWar. Completes the story through quest 7985, then
-- fights in sevencircleswar r9 Left with quests 7980, 7981 and 7985 accepted,
-- turning them in whenever ready. Fights with the equipped class; XP and gold
-- boosts are not used. Stops at the level or gold target; a level 100 account
-- skips the level goal and farms gold only.

local IS_MAIN = bot.isMain()

local M = {}
local MAX_LEVEL = 100
local DEFAULT_GOLD = 100000000
local REPORT_MS = 30000
local QUESTS = { 7980, 7981, 7985 }

local Story = require("bots.story.legion.seven-circles-war")

local function playerLevel()
    return tonumber(engine.player.level) or 0
end

local function playerGold()
    return tonumber(engine.player.gold) or 0
end

local function reached(levelTarget, goldTarget)
    if levelTarget > MAX_LEVEL then
        return playerGold() >= goldTarget
    end
    return playerLevel() >= levelTarget or playerGold() >= goldTarget
end

local function loadQuests()
    for _, id in ipairs(QUESTS) do
        local q = bot.quest(id)
        local known, err = q.ensureKnown()
        if not known then
            return false, "quest " .. id .. " did not load: " .. tostring(err)
        end
        if not q.isUnlocked() then
            return false, "quest " .. id .. " is not unlocked"
        end
    end
    return true
end

local function ensureQuests()
    for _, id in ipairs(QUESTS) do
        local q = bot.quest(id)
        if not q.isAccepted() then
            local ok, err = q.accept()
            if not ok then
                return false, "quest " .. id .. " did not accept: " .. tostring(err)
            end
        end
    end
    return true
end

local function turnInReady()
    local turned = false
    for _, id in ipairs(QUESTS) do
        local q = bot.quest(id)
        if q.isAccepted() and q.isReady() then
            local ok, err = q.turnIn()
            if not ok then
                return false, "quest " .. id .. " turn-in failed: " .. tostring(err)
            end
            turned = true
        end
    end
    return turned
end

local lastReport = -REPORT_MS

local function report(levelTarget, goldTarget, force)
    local now = engine.now()
    if not force and now - lastReport < REPORT_MS then return end
    lastReport = now
    local levelGoal = levelTarget > MAX_LEVEL and "max" or tostring(levelTarget)
    print("Seven Circles War: level " .. playerLevel() .. "/" .. levelGoal
        .. ", gold " .. playerGold() .. "/" .. goldTarget)
end

function M.farm(levelTarget, goldTarget)
    if levelTarget == nil then
        levelTarget = playerLevel() >= MAX_LEVEL and MAX_LEVEL + 1 or MAX_LEVEL
    end
    goldTarget = goldTarget or DEFAULT_GOLD
    if reached(levelTarget, goldTarget) then
        print("Seven Circles War: target already reached at level " .. playerLevel()
            .. " and " .. playerGold() .. " gold")
        return true
    end
    if not Story.circlesWar({ through = 7985 }) then
        print("Seven Circles War: story did not complete")
        return false
    end
    local loaded, loadErr = loadQuests()
    if not loaded then
        print("Seven Circles War: " .. loadErr)
        return false
    end
    local arrived = bot.travel("sevencircleswar", "r9", "Left")
    if arrived == false then
        print("Seven Circles War: could not reach sevencircleswar r9")
        return false
    end
    bot.drop.add("Souls of Heresy")
    bot.drop.add("Essence of Violence")
    bot.checkpoint()
    report(levelTarget, goldTarget, true)
    while not reached(levelTarget, goldTarget) do
        local accepted, acceptErr = ensureQuests()
        if not accepted then
            print("Seven Circles War: " .. acceptErr)
            return false
        end
        local turned, turnErr = turnInReady()
        if turnErr then
            print("Seven Circles War: " .. turnErr)
            return false
        end
        if reached(levelTarget, goldTarget) then break end
        if not turned then
            if bot.cell() ~= "r9" then
                local back = bot.travel("sevencircleswar", "r9", "Left")
                if back == false then
                    print("Seven Circles War: could not return to r9")
                    return false
                end
                bot.checkpoint()
            end
            local result = bot.kill(function() return true end, { timeout = 120000 })
            if result ~= "killed" then
                bot.wait(result == "player_dead" and 1000 or 500)
            end
        end
        report(levelTarget, goldTarget)
    end
    report(levelTarget, goldTarget, true)
    print("Seven Circles War: target reached")
    return true
end

M.main = M.farm

if IS_MAIN then
    M.main()
end

return M
