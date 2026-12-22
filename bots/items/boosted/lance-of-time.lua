--- name: Lance of Time
--- keywords: lance of time, lot, weapon, item, lightcaster

-- Lance of Time, ported from Other/Weapons/LanceOfTime.cs: accept
-- quest 4512, hunt the Infernal Imp in celestialrealm for 500
-- Captured Time, turn in for the lance (a floor reward, picked up on
-- the turn-in). Skua equips a farm class for the grind; that swap is
-- not ported, as in the other item ports, so bring a farm-capable
-- class.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local WEAPON = "Lance of Time"
local QUEST = 4512
local MAP = "celestialrealm"
local MONSTER = "Infernal Imp"

function M.main()
    if bot.inventory.owns(WEAPON) then
        print("LanceOfTime: already owned")
        return true
    end

    local quest = bot.quest(QUEST)
    local known, why = quest.ensureKnown()
    if not known then
        print("LanceOfTime: quest " .. QUEST
            .. " did not load: " .. tostring(why))
        return false
    end
    local need = quest.data().turnin[1]

    print("LanceOfTime: hunting " .. MONSTER .. " in " .. MAP
        .. " for " .. tostring(need.qty) .. " quest items")
    local ok, err = Shared.completeQuest(QUEST, MAP, {
        { monster = MONSTER, item = need.item, qty = need.qty },
    }, { register_rewards = true })
    if not ok then
        print("LanceOfTime: " .. tostring(err))
        print("LanceOfTime: not acquired")
        return false
    end
    print("LanceOfTime: acquired")
    return true
end

M.getLanceOfTime = M.main

if IS_MAIN then
    M.main()
end

return M
