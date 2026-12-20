--- name: Avatar Of Death's Scythe
--- keywords: avatar of deaths scythe, aods, weapon, item, lightcaster

-- Avatar Of Death's Scythe, ported from
-- Other/Weapons/AvatarOfDeathsScythe.cs: accept quest 4511, hunt the
-- Underworld Hound in lostruins for 500 Energy of Death, turn in for
-- the scythe (a floor reward, picked up on the turn-in). Skua equips a
-- farm class for the grind; that swap is not ported, as in the other
-- item ports, so bring a farm-capable class.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local WEAPON = "Avatar Of Death's Scythe"
local QUEST = 4511
local MAP = "lostruins"
local MONSTER = "Underworld Hound"

function M.main()
    if bot.inventory.owns(WEAPON) then
        print("AvatarOfDeathsScythe: already owned")
        return true
    end

    local quest = bot.quest(QUEST)
    local known, why = quest.ensureKnown()
    if not known then
        print("AvatarOfDeathsScythe: quest " .. QUEST
            .. " did not load: " .. tostring(why))
        return false
    end
    local need = quest.data().turnin[1]

    print("AvatarOfDeathsScythe: hunting " .. MONSTER .. " in " .. MAP
        .. " for " .. tostring(need.qty) .. " quest items")
    local ok, err = Shared.completeQuest(QUEST, MAP, {
        { monster = MONSTER, item = need.item, qty = need.qty },
    }, { register_rewards = true })
    if not ok then
        print("AvatarOfDeathsScythe: " .. tostring(err))
        print("AvatarOfDeathsScythe: not acquired")
        return false
    end
    print("AvatarOfDeathsScythe: acquired")
    return true
end

M.getAvatarOfDeathsScythe = M.main

if IS_MAIN then
    M.main()
end

return M
