--- name: Celestial Realm Merge
--- keywords: celestial realm, merge, celestialrealm, celestial wings of guiding, infernal token, uncorrupt spear feather
--- select[Item]: Knight of the Fallen, Impure Wings, Vile Knight Cape, Fiery Infernal Helm, Knight of the Fallen Helm, Infernal Helm, Spear of the Fallen, Celestial Knight, Celestial Knight Helm, Uncorrupt Celestial Spear, Exalted Golden Guardian, Celestial Amadis, Celestial Double Wings, Prismatic Austere Wings, Avatar Of Life, Devout Celestial Hood, Avatar Of Life Hood, Sanctified Wings of Life, Radiant Hood of Life, Prismatic Wings of Life, Gilded Prismatic Life Wings, Avatar Of Life Aura Wings, Celestial Amadis Helm, Celestial Defender, Celestial Defender Helm, Celestial Accoutrements, High Celestial Priest, High Celestial Staff, Haloed Hood of Light, Celestial Faceplate, Celestial Defender Mace, Celestial Wings of Guiding
--- input[Quantity]: number, 1

-- Celestial Realm merge shop (132 in celestialrealm), a
-- port of Other/MergeShops/CelestialRealmMerge.cs. Costs
-- come from the shop row at runtime through lib.merge.
-- Uncorrupt Spear Feather is the turn-in reward of quest
-- 4508 (Diabolical Warlord in lostruinswar); Skua runs the
-- whole Queen of Monsters story first, so the farm needs
-- 4508 unlocked and says so when it is not.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function spearFeatherFarm(item, quant)
    if owned(item) >= quant then return true end
    bot.drop.add(item)
    while owned(item) < quant do
        local q, err = Shared.acceptQuest(4508)
        if not q then
            print("CelestialRealmMerge: quest 4508 did not accept "
                .. "(Queen of Monsters story needed first): "
                .. tostring(err))
            return false
        end
        local ok, huntErr = Shared.huntMonster("lostruinswar",
            "Diabolical Warlord", "Diabolical Warlord Defeated!", 1,
            { timeout = false, quest = q })
        if not ok then
            print("CelestialRealmMerge: hunt Diabolical Warlord failed: "
                .. tostring(huntErr))
            return false
        end
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            print("CelestialRealmMerge: quest 4508 turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        q.waitChain()
    end
    return true
end

local Merge = require("lib.merge").create({
    label = "Celestial Realm Merge",
    shop = 132,
    map = "celestialrealm",
    defaultItem = "Celestial Wings of Guiding",
    ingredients = {
        ["Infernal Token"] = { map = "celestialrealm",
            monster = "Fallen Knight" },
        ["Uncorrupt Spear Feather"] = { kind = "farm",
            farm = spearFeatherFarm },
        ["Diabolical Minion's Seed"] = { map = "lostruinswar",
            monster = "Diabolical Warlord" },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
