--- name: Spoils of Light Merge
--- keywords: spoils of light, merge, lightguardwar, inquisitor of the light, medal of light, citadel crusader
--- select[Item]: Crusader of the Light, Furred Cape of the Light, Runed Crusader Morph, Runed Crusader Locks, High Crusader, High Crusader Morph, High Crusader Locks, High Crusader Light Blade, Blade + Ruff of the Light, Inquisitor of the Light, Inquisitor's Helm of the Light, Inquisitor's Locks of the Light, Inquisitor's Bright Blade
--- input[Quantity]: number, 1

-- Spoils of Light merge shop (1643 in lightguardwar), a
-- port of Other/MergeShops/SpoilsofLightMerge.cs. Costs
-- come from the shop row at runtime through lib.merge. The
-- eight cost items are the reward choices of the Lightguard
-- medal quests (6560/6562/6566): Skua registers all five
-- quests and hunts Citadel Crusaders in r2; here each item
-- farms its own quest to a turn-in picking that reward
-- (Medal of Light and the Apprentice set from 6560,
-- Medal of Honor from 6562, Medal of Justice from 6566).
-- "Ruff, Blade and Cape of the Light" is absent from the Item
-- select: select lists split on commas, so the name cannot be
-- offered there (module.buy by name still works).

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local function medalFarm(questId, needItem, needQty)
    return function(item, quant)
        local function owned()
            return bot.inventory.count(item)
                + bot.inventory.count(item, "house")
        end
        if owned() >= quant then return true end
        bot.drop.add(item)
        while owned() < quant do
            local q, err = Shared.acceptQuest(questId)
            if not q then
                print("SpoilsOfLightMerge: quest " .. questId
                    .. " did not accept: " .. tostring(err))
                return false
            end
            local ok, huntErr = Shared.huntMonster("lightguardwar",
                "Citadel Crusader", needItem, needQty,
                { timeout = false, quest = q })
            if not ok then
                print("SpoilsOfLightMerge: hunt " .. needItem
                    .. " failed: " .. tostring(huntErr))
                return false
            end
            local turned, turnErr = Shared.turnIn(q, {
                register_rewards = true, choice = item })
            if not turned then
                print("SpoilsOfLightMerge: quest " .. questId
                    .. " turn-in failed: " .. tostring(turnErr))
                return false
            end
            q.waitChain()
        end
        return true
    end
end

local LIGHT_QUEST = { kind = "farm",
    farm = medalFarm(6560, "Lightguard Medals", 5) }

local Merge = require("lib.merge").create({
    label = "Spoils of Light Merge",
    shop = 1643,
    map = "lightguardwar",
    defaultItem = "Inquisitor of the Light",
    ingredients = {
        ["Apprentice of the Light"] = LIGHT_QUEST,
        ["Furred Ruff of the Light"] = LIGHT_QUEST,
        ["Apprentice of the Light Hair"] = LIGHT_QUEST,
        ["Apprentice of the Light Locks"] = LIGHT_QUEST,
        ["Citadel's Light Blade"] = LIGHT_QUEST,
        ["Medal of Light"] = LIGHT_QUEST,
        ["Medal of Honor"] = { kind = "farm",
            farm = medalFarm(6562, "Bone Marrow", 3) },
        ["Medal of Justice"] = { kind = "farm",
            farm = medalFarm(6566, "Gunpowder", 3) },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
