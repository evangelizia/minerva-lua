--- name: DoomLegacy Merge
--- keywords: doomlegacy, doom legacy, merge, stonewood, zealous crown, shadowscythe, cryptborg, doommaster
--- select[Item]: High ShadowScythe Trooper, High ShadowScythe Rogue, High ShadowScythe Mage, High ShadowScythe Trooper's Helm, High ShadowScythe Rogue's Helm, High ShadowScythe Hat + Locks, High ShadowScythe Mage's Hat, High ShadowScythe Mage's Rune, High ShadowScythe Rogue's Cape, High ShadowScythe Trooper's Cape, High ShadowScythe Blade, High ShadowScythe Staff, High Reversed Shadow Daggers, High ShadowScythe Daggers, Zealous Aegis Paladin, Zealous Crown, Zealous Great Helm, Zealous Miter, Zealous Miter And Stola, Zealous Seraphim Cape, Zealous Light of Fate, Necrodrone Trooper, Necrodrone Rogue, Necrodrone Mage, Charged Cryptborg, Cryptborg Laser Mount, Cryptborg Laser Blade, Charged Cryptborg Helm, FireMaster, FireMaster's Horns, FireMaster's Cape, FireMaster's Whip
--- input[Quantity]: number, 1

-- DoomLegacy merge shop (1899 in stonewood), a port of
-- Other/MergeShops/DoomLegacyMerge.cs. Costs come from the
-- shop row at runtime through lib.merge. Trooper/Rogue/Mage
-- pieces drop off the thorngarde placement guardians;
-- Zealous and Cryptborg pieces off Kalron the Cryptborg;
-- Salvaged Deadtech Node and Zealous Badge are turn-in
-- rewards of quests 7601 and 7616 in thorngarde/techdungeon.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function huntMapIdFarm(map, mapId)
    return function(item, quant)
        if owned(item) >= quant then return true end
        bot.travel(map)
        local cell
        for id, row in pairs(engine.placements()) do
            if tonumber(id) == mapId then
                cell = row.cell
                break
            end
        end
        if not cell then
            print("DoomLegacyMerge: no placement for monster " .. mapId)
            return false
        end
        bot.drop.add(item)
        local ok, err = Shared.huntInCell(map, cell, "Left", mapId, item,
            quant, { timeout = false })
        if not ok then
            print("DoomLegacyMerge: hunt for " .. item .. " failed: "
                .. tostring(err))
        end
        return ok
    end
end

local function loopQuest(questId, needs, bestStack)
    return function(item, quant)
        if owned(item) >= quant then return true end
        bot.drop.add(item)
        while owned(item) < quant do
            local q, err = Shared.acceptQuest(questId)
            if not q then
                print("DoomLegacyMerge: quest " .. questId
                    .. " did not accept: " .. tostring(err))
                return false
            end
            for _, need in ipairs(needs) do
                local ok, huntErr = Shared.huntItem(need.map, need,
                    { timeout = false, quest = q })
                if not ok then
                    print("DoomLegacyMerge: hunt " .. need.item
                        .. " failed: " .. tostring(huntErr))
                    return false
                end
            end
            local choice
            if bestStack then
                local data = q.data()
                local choices = data and data.reward_items
                    and data.reward_items.itemsC or {}
                local bestQty = 0
                for _, row in ipairs(choices) do
                    if row.name == item and (row.qty or 1) > bestQty then
                        choice, bestQty = row.item_id, row.qty or 1
                    end
                end
            end
            local turned, turnErr = Shared.turnIn(q, {
                register_rewards = true, choice = choice })
            if not turned then
                print("DoomLegacyMerge: quest " .. questId
                    .. " turn-in failed: " .. tostring(turnErr))
                return false
            end
            q.waitChain()
        end
        return true
    end
end

local TROOPER = { kind = "farm", farm = huntMapIdFarm("thorngarde", 2) }
local ROGUE = { kind = "farm", farm = huntMapIdFarm("thorngarde", 3) }
local MAGE = { kind = "farm", farm = huntMapIdFarm("thorngarde", 5) }
local KALRON = { map = "techdungeon", monster = "Kalron the Cryptborg" }

local Merge = require("lib.merge").create({
    label = "DoomLegacy Merge",
    shop = 1899,
    map = "stonewood",
    defaultItem = "Zealous Crown",
    ingredients = {
        ["Shadowscythe Trooper"] = TROOPER,
        ["ShadowScythe Trooper's Helm"] = TROOPER,
        ["ShadowScythe Trooper's Cape"] = TROOPER,
        ["ShadowScythe Blade"] = TROOPER,
        ["Salvaged Deadtech Node"] = { kind = "farm", farm = loopQuest(7601, {
            { map = "thorngarde", monster = "CryptHacker",
              item = "Deadtech Power Core", qty = 7 },
            { map = "thorngarde", monster = "CryptHacker",
              item = "CryptHacker Circuitry", qty = 15 },
            { map = "thorngarde", monster = "NecroMech",
              item = "NecroMech Targeting Systems", qty = 5 },
            { map = "thorngarde", monster = "Zyrus the BioKnight",
              item = "BioKnight Engine", qty = 3 },
        }, true) },
        ["ShadowScythe Rogue"] = ROGUE,
        ["ShadowScythe Rogue's Helm"] = ROGUE,
        ["ShadowScythe Rogue's Cape"] = ROGUE,
        ["ShadowScythe Reversed Daggers"] = ROGUE,
        ["ShadowScythe Daggers"] = ROGUE,
        ["ShadowScythe Mage"] = MAGE,
        ["ShadowScythe Mage's Hat"] = MAGE,
        ["ShadowScythe Mage's Hat + Locks"] = MAGE,
        ["ShadowScythe Mage's Rune"] = MAGE,
        ["ShadowScythe Staff"] = MAGE,
        ["Zealous Paladin"] = KALRON,
        ["Zealous Veil"] = KALRON,
        ["Zealous Cherubs"] = KALRON,
        ["Cryptborg"] = KALRON,
        ["Cryptborg Wrap"] = KALRON,
        ["Cryptborg Torpedo"] = KALRON,
        ["Cryptborg Blade"] = KALRON,
        ["Cryptborg Helm"] = KALRON,
        ["Zealous Badge"] = { kind = "farm", farm = loopQuest(7616, {
            { map = "techdungeon", monster = "Kalron the Cryptborg",
              item = "Immutable Dedication", qty = 7 },
            { map = "techdungeon", monster = "DoomBorg Guard",
              item = "Paladin Armor Scraps", qty = 30 },
        }) },
        ["Zealous Rays Of Light"] = { map = "stonewood",
            monster = "BioKnight" },
        ["Zealous Censer"] = { map = "stonewood", monster = "BioKnight" },
        ["Deadtech Booster"] = { map = "stonewooddeep", cell = "r2",
            pad = "Left" },
        ["DoomMaster"] = { map = "stonewood", monster = "Sir Kut" },
        ["DoomMaster Horns"] = { map = "stonewood", monster = "Sir Kut" },
        ["DoomMaster's Wrap"] = { map = "stonewood", monster = "Sir Kut" },
        ["DoomMaster's Whip"] = { map = "stonewood", monster = "Sir Kut" },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
