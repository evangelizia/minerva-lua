--- name: Guardian of Spirits' Blade
--- keywords: guardian of spirits blade, gosb, weapon, item, lightcaster

-- Guardian of Spirits' Blade, ported from
-- Other/Weapons/GuardianOfSpiritsBlade.cs: accept quest 4510, hunt the
-- Fallen Knight in celestialrealm for 500 Trapped Spirits, turn in for
-- the blade (a floor reward, picked up on the turn-in). Skua equips a
-- farm class for the grind; that swap is not ported, as in the other
-- item ports, so bring a farm-capable class.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local WEAPON = "Guardian of Spirits' Blade"
local QUEST = 4510
local MAP = "celestialrealm"
local MONSTER = "Fallen Knight"

function M.main()
    if bot.inventory.owns(WEAPON) then
        print("GuardianOfSpiritsBlade: already owned")
        return true
    end

    local quest = bot.quest(QUEST)
    local known, why = quest.ensureKnown()
    if not known then
        print("GuardianOfSpiritsBlade: quest " .. QUEST
            .. " did not load: " .. tostring(why))
        return false
    end
    local need = quest.data().turnin[1]

    print("GuardianOfSpiritsBlade: hunting " .. MONSTER .. " in " .. MAP
        .. " for " .. tostring(need.qty) .. " quest items")
    local ok, err = Shared.completeQuest(QUEST, MAP, {
        { monster = MONSTER, item = need.item, qty = need.qty },
    }, { register_rewards = true })
    if not ok then
        print("GuardianOfSpiritsBlade: " .. tostring(err))
        print("GuardianOfSpiritsBlade: not acquired")
        return false
    end
    print("GuardianOfSpiritsBlade: acquired")
    return true
end

M.getGuardianOfSpiritsBlade = M.main

if IS_MAIN then
    M.main()
end

return M
