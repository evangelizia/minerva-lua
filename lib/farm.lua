local M = {}

local MAX_LEVEL = 100
local DEFAULT_GOLD = 100000000
local REPORT_MS = 30000
local KILL_TIMEOUT = 120000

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

local function loadQuests(opts)
    for _, id in ipairs(opts.quests) do
        local q = bot.quest(id)
        local known, err = q.ensureKnown()
        if not known then
            return false, "quest " .. id .. " did not load: " .. tostring(err)
        end
        if opts.require_unlocked and not q.isUnlocked() then
            return false, "quest " .. id .. " is not unlocked"
        end
    end
    return true
end

local function ensureQuests(opts)
    local accepted = false
    for _, id in ipairs(opts.quests) do
        local q = bot.quest(id)
        if q.isAccepted() then
            accepted = true
        elseif q.isUnlocked() then
            local ok, err = q.accept()
            if not ok then
                return false, "quest " .. id .. " did not accept: " .. tostring(err)
            end
            accepted = true
        elseif opts.require_unlocked then
            return false, "quest " .. id .. " is not unlocked"
        end
    end
    if not accepted then
        return false, opts.no_quest_error or "no farm quest is unlocked"
    end
    return true
end

local function turnInReady(opts)
    local turned = false
    for _, id in ipairs(opts.quests) do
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

local function reporter(label, reportMs)
    local lastReport = -reportMs
    return function(levelTarget, goldTarget, force)
        local now = engine.now()
        if not force and now - lastReport < reportMs then return end
        lastReport = now
        local levelGoal = levelTarget > MAX_LEVEL and "max" or tostring(levelTarget)
        print(label .. ": level " .. playerLevel() .. "/" .. levelGoal
            .. ", gold " .. playerGold() .. "/" .. goldTarget)
    end
end

function M.run(opts, levelTarget, goldTarget)
    local label = opts.label
    if levelTarget == nil then
        levelTarget = playerLevel() >= MAX_LEVEL and MAX_LEVEL + 1 or MAX_LEVEL
    end
    goldTarget = goldTarget or DEFAULT_GOLD
    if reached(levelTarget, goldTarget) then
        print(label .. ": target already reached at level " .. playerLevel()
            .. " and " .. playerGold() .. " gold")
        return true
    end
    if opts.before then
        local ok, err = opts.before()
        if not ok then
            print(label .. ": " .. tostring(err or "prerequisite failed"))
            return false
        end
    end
    local loaded, loadErr = loadQuests(opts)
    if not loaded then
        print(label .. ": " .. loadErr)
        return false
    end
    local arrived = bot.travel(opts.map, opts.cell, opts.pad)
    if arrived == false then
        print(label .. ": could not reach " .. tostring(opts.map) .. " "
            .. tostring(opts.cell))
        return false
    end
    for _, drop in ipairs(opts.drops or {}) do
        bot.drop.add(drop)
    end
    bot.checkpoint()
    local report = reporter(label, opts.report_ms or REPORT_MS)
    report(levelTarget, goldTarget, true)
    while not reached(levelTarget, goldTarget) do
        local accepted, acceptErr = ensureQuests(opts)
        if not accepted then
            print(label .. ": " .. acceptErr)
            return false
        end
        local turned, turnErr = turnInReady(opts)
        if turnErr then
            print(label .. ": " .. turnErr)
            return false
        end
        if reached(levelTarget, goldTarget) then break end
        if not turned then
            if bot.cell() ~= opts.cell then
                local back = bot.travel(opts.map, opts.cell, opts.pad)
                if back == false then
                    print(label .. ": could not return to " .. tostring(opts.cell))
                    return false
                end
                bot.checkpoint()
            end
            local result = bot.kill(function() return true end,
                { timeout = KILL_TIMEOUT, stop_on_death = true })
            if result ~= "killed" then
                bot.wait(result == "player_dead" and 1000 or 500)
            end
        end
        report(levelTarget, goldTarget)
    end
    report(levelTarget, goldTarget, true)
    print(label .. ": target reached")
    return true
end

return M
