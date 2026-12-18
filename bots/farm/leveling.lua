--- name: Leveling 1-100
--- keywords: leveling, levelling, level, xp, exp, experience, farm, icestormarena, battlegrounde, undead giant

-- Leveling farm: a port of Skua's Leveling script and CoreFarms.Experience.
-- Stages by level: Oaklore Bone Berserker to 10, Undead Giant to 20 after
-- its unlock chain, then the IceStorm Arena and BattleGround E brackets to
-- 100. Skua's class swaps, boosts and class rank-up mode are not ported; the
-- script fights with whatever class is equipped.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAX_LEVEL = 100
local KILL_TIMEOUT = 120000

local function playerLevel()
    return tonumber(bot.player.level) or 0
end

local function undeadGiantUnlock()
    local unlock = bot.quest(177)
    local known, why = unlock.ensureKnown()
    if not known then
        print("Leveling: quest 177 did not load: " .. tostring(why))
        return false
    end
    -- 177 unlocks 178; 178 itself is not complete until the first turn-in.
    if unlock.isCompleted() then return true end
    print("Leveling: unlocking Undead Giant (quest 178)")
    local chain = {
        { id = 183, map = "portalundead", steps = {
            { kill = { item = "Defeated Fire Mage", qty = 4,
                monster = "Skeletal Fire Mage", cell = "Enter", pad = "Left" } } } },
        { id = 176, map = "swordhavenundead", steps = {
            { kill = { item = "Slain Skeletal Soldier", qty = 5,
                monster = "Skeletal Soldier" } } } },
        { id = 177, map = "swordhavenundead", steps = {
            { kill = { item = "Frozen Bonehead", qty = 6,
                monster = "Skeletal Ice Mage" } } } },
    }
    for _, step in ipairs(chain) do
        local ok, err = Shared.completeQuest(step.id, step.map, step.steps)
        if not ok then
            print("Leveling: unlock quest " .. step.id .. " failed: " .. tostring(err))
            return false
        end
    end
    return true
end

local STAGES = {
    { max = 10, label = "Oaklore Bone Berserker", map = "oaklore", cell = "r3",
        pad = "Left", quests = { 4007, 6257 } },
    { max = 20, label = "Undead Giant", map = "swordhavenundead", cell = "Gates",
        pad = "Left", quests = { 178 }, unlock = undeadGiantUnlock },
    { max = 25, label = "IceStorm Arena r7", map = "icestormarena", cell = "r7",
        pad = "Left", quests = { 6628 } },
    { max = 30, label = "IceStorm Arena r10", map = "icestormarena", cell = "r10",
        pad = "Left", quests = {} },
    { max = 50, label = "IceStorm Arena r11", map = "icestormarena", cell = "r11",
        pad = "Left", quests = { 6629 } },
    { max = 61, label = "IceStorm Arena r16", map = "icestormarena", cell = "r16",
        pad = "Left", quests = {} },
    { max = 75, label = "BattleGround E", map = "battlegrounde", cell = "r2",
        pad = "center", quests = { 3991, 3992 } },
    { max = 100, label = "IceStorm Under", map = "icestormunder", cell = "r2",
        pad = "Top", quests = {} },
}

local function registerQuestDrops(quests)
    for _, id in ipairs(quests) do
        local data = bot.quest(id).data()
        local drops = {}
        for _, need in ipairs(data and data.turnin or {}) do
            drops[#drops + 1] = need.item
        end
        if #drops > 0 then bot.drop.add(drops) end
    end
end

local function serviceQuests(quests)
    for _, id in ipairs(quests) do
        local q = bot.quest(id)
        if q.isAccepted() then
            if q.isReady() then
                local ok, err = q.turnIn()
                if not ok then
                    return false, "quest " .. id .. " turn-in failed: " .. tostring(err)
                end
            end
        elseif q.isUnlocked() then
            q.accept()
        end
    end
    return true
end

local function farmStage(stage, target)
    local goal = math.min(stage.max, target)
    if playerLevel() >= goal then return true end
    if stage.unlock and not stage.unlock() then return false end
    for _, id in ipairs(stage.quests) do
        local q = bot.quest(id)
        local known, why = q.ensureKnown()
        if not known then
            print("Leveling (" .. stage.label .. "): quest " .. id
                .. " did not load: " .. tostring(why))
            return false
        end
    end
    registerQuestDrops(stage.quests)
    local arrived = bot.travel(stage.map, stage.cell, stage.pad)
    if arrived == false then
        print("Leveling (" .. stage.label .. "): could not reach "
            .. tostring(stage.map) .. " " .. tostring(stage.cell))
        return false
    end
    bot.checkpoint()
    print("Leveling (" .. stage.label .. "): level " .. playerLevel() .. "/" .. goal)
    local lastLevel = playerLevel()
    while playerLevel() < goal do
        local serviced, serviceErr = serviceQuests(stage.quests)
        if not serviced then
            print("Leveling (" .. stage.label .. "): " .. tostring(serviceErr))
            bot.checkpoint(nil)
            return false
        end
        if playerLevel() ~= lastLevel then
            lastLevel = playerLevel()
            print("Leveling (" .. stage.label .. "): level " .. lastLevel .. "/" .. goal)
        end
        if playerLevel() >= goal then break end
        if bot.cell() ~= stage.cell then
            local back = bot.travel(stage.map, stage.cell, stage.pad)
            if back == false then
                print("Leveling (" .. stage.label .. "): could not return to "
                    .. tostring(stage.cell))
                bot.checkpoint(nil)
                return false
            end
            bot.checkpoint()
        end
        local result = bot.kill(function() return true end, { timeout = KILL_TIMEOUT })
        if result ~= "killed" then
            bot.wait(result == "player_dead" and 1000 or 500)
        end
    end
    bot.checkpoint(nil)
    print("Leveling (" .. stage.label .. "): done at level " .. playerLevel())
    return true
end

function M.farm(levelTarget)
    local target = math.min(tonumber(levelTarget) or MAX_LEVEL, MAX_LEVEL)
    if playerLevel() >= target then
        print("Leveling: already level " .. playerLevel() .. " (target " .. target .. ")")
        return true
    end
    print("Leveling: farming to level " .. target .. " (currently " .. playerLevel() .. ")")
    for _, stage in ipairs(STAGES) do
        if playerLevel() >= target then break end
        if not farmStage(stage, target) then
            print("Leveling: stopped at level " .. playerLevel() .. "/" .. target)
            return false
        end
    end
    local reached = playerLevel() >= target
    print("Leveling: " .. playerLevel() .. "/" .. target
        .. (reached and " reached" or " not reached"))
    return reached
end

M.main = M.farm

if IS_MAIN then
    M.main()
end

return M
