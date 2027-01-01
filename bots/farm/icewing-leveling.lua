--- name: Icewing Leveling
--- keywords: leveling, levelling, level, xp, exp, experience, farm, icewing, warlord icewing, king rimescar, member, 75, 100
--- input[Target level]: number, 100

-- Icewing leveling farm: /join icewing is a level 75+ locked zone with
-- Warlord Icewing (level 100) and King Rimescar's repeatable quests
-- 6632 (Warlord Icewing!, 75,000 XP) and 6635 (Warlord Icewing!
-- (Member), 100,000 XP). Each kill drops Warlord Icewing Defeated,
-- turned in for the quest's XP. Members run 6635. Fights with the
-- equipped class; bring a solo-capable one. No class swaps or boosts.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAX_LEVEL = 100
local MIN_LEVEL = 75
local MAP = "icewing"
local MONSTER = "Warlord Icewing"
local DROP = "Warlord Icewing Defeated"
local QUEST = 6632
local QUEST_MEMBER = 6635
local REPORT_MS = 30000

local function playerLevel()
    return tonumber(bot.player.level) or 0
end

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function pickQuest()
    local order = engine.player.upgraded
        and { QUEST_MEMBER, QUEST } or { QUEST, QUEST_MEMBER }
    local reasons = {}
    for _, id in ipairs(order) do
        local q = bot.quest(id)
        local known, why = q.ensureKnown()
        if not known then
            reasons[#reasons + 1] = id .. " did not load: " .. tostring(why)
        elseif not q.isUnlocked() then
            reasons[#reasons + 1] = id .. " is locked"
        else
            return q
        end
    end
    return nil, table.concat(reasons, "; ")
end

function M.farm(levelTarget)
    local target = math.floor(tonumber(levelTarget) or MAX_LEVEL)
    if target < 1 then target = 1 end
    if target > MAX_LEVEL then target = MAX_LEVEL end
    if playerLevel() >= target then
        print("Icewing Leveling: already level " .. playerLevel()
            .. " (target " .. target .. ")")
        return true
    end
    if playerLevel() < MIN_LEVEL then
        print("Icewing Leveling: icewing needs level " .. MIN_LEVEL
            .. " (at level " .. playerLevel() .. ")")
        return false
    end
    local q, why = pickQuest()
    if not q then
        print("Icewing Leveling: no Warlord Icewing quest available: "
            .. tostring(why))
        return false
    end
    bot.drop.add(DROP)
    print("Icewing Leveling: farming to level " .. target
        .. " (currently " .. playerLevel() .. ") in " .. MAP
        .. " with quest " .. q.id)
    local nextReport = engine.now() + REPORT_MS
    while playerLevel() < target do
        if not q.isAccepted() then
            local accepted, err = Shared.acceptQuest(q.id)
            if not accepted then
                print("Icewing Leveling: quest " .. q.id
                    .. " did not accept: " .. tostring(err))
                return false
            end
        end
        local hunted, huntErr = Shared.huntMonster(MAP, MONSTER, DROP, 1,
            { timeout = false, quest = q })
        if not hunted then
            print("Icewing Leveling: hunt failed: " .. tostring(huntErr))
            bot.checkpoint(nil)
            return false
        end
        if not q.isReady() then
            print("Icewing Leveling: quest " .. q.id
                .. " is not ready after hunting " .. DROP)
            bot.checkpoint(nil)
            return false
        end
        local turned, err = Shared.turnIn(q)
        if not turned then
            print("Icewing Leveling: quest " .. q.id
                .. " turn-in failed: " .. tostring(err))
            bot.checkpoint(nil)
            return false
        end
        if playerLevel() < target and engine.now() >= nextReport then
            print("Icewing Leveling: level " .. playerLevel() .. "/" .. target)
            nextReport = engine.now() + REPORT_MS
        end
    end
    bot.checkpoint(nil)
    print("Icewing Leveling: level " .. playerLevel() .. "/" .. target
        .. " reached")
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
