--- name: Lich War XP + Gold
--- keywords: lich, lichwar, lich war, grimskull, noxus, gold, xp, exp, experience, farm, max, 100, level, leveling, member

-- Lich War XP and gold farm: a port of LichwarGoldXP's farm loop without the
-- army sync. Members only: joins lichwar r6 Left with the repeatable medal
-- quests 10282 and 10283 accepted, kills war enemies and turns the medals in
-- whenever ready. Fights with the equipped class; boosts are not used. Stops
-- at the level or gold target; a level 100 account skips the level goal and
-- farms gold only.

local IS_MAIN = bot.isMain()

local M = {}
local MAX_LEVEL = 100
local DEFAULT_GOLD = 100000000
local REPORT_MS = 30000
local QUESTS = { 10282, 10283 }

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
    end
    return true
end

-- 10283 opens once 10282 has been turned in at least once, so an account
-- starting the cycle accepts only 10282 until that value advances.
local function ensureQuests()
    local accepted = false
    for _, id in ipairs(QUESTS) do
        local q = bot.quest(id)
        if q.isAccepted() then
            accepted = true
        elseif q.isUnlocked() then
            local ok, err = q.accept()
            if not ok then
                return false, "quest " .. id .. " did not accept: " .. tostring(err)
            end
            accepted = true
        end
    end
    if not accepted then
        return false, "no Lich War medal quest is unlocked"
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
    print("Lich War: level " .. playerLevel() .. "/" .. levelGoal
        .. ", gold " .. playerGold() .. "/" .. goldTarget)
end

function M.farm(levelTarget, goldTarget)
    if not engine.player.upgraded then
        print("Lich War: members only")
        return false
    end
    if levelTarget == nil then
        levelTarget = playerLevel() >= MAX_LEVEL and MAX_LEVEL + 1 or MAX_LEVEL
    end
    goldTarget = goldTarget or DEFAULT_GOLD
    if reached(levelTarget, goldTarget) then
        print("Lich War: target already reached at level " .. playerLevel()
            .. " and " .. playerGold() .. " gold")
        return true
    end
    local loaded, loadErr = loadQuests()
    if not loaded then
        print("Lich War: " .. loadErr)
        return false
    end
    local arrived = bot.travel("lichwar", "r6", "Left")
    if arrived == false then
        print("Lich War: could not reach lichwar r6")
        return false
    end
    bot.drop.add("Grimskull's Favor")
    bot.checkpoint()
    report(levelTarget, goldTarget, true)
    while not reached(levelTarget, goldTarget) do
        local accepted, acceptErr = ensureQuests()
        if not accepted then
            print("Lich War: " .. acceptErr)
            return false
        end
        local turned, turnErr = turnInReady()
        if turnErr then
            print("Lich War: " .. turnErr)
            return false
        end
        if reached(levelTarget, goldTarget) then break end
        if not turned then
            if bot.cell() ~= "r6" then
                local back = bot.travel("lichwar", "r6", "Left")
                if back == false then
                    print("Lich War: could not return to r6")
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
    print("Lich War: target reached")
    return true
end

M.main = M.farm

if IS_MAIN then
    M.main()
end

return M
