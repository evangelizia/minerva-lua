--- name: Dirtlickers Merge
--- keywords: dirtlickers merge, iron dreadsaw, raw dreadsaw, shadow legacy, nulgath nation house, pink star diamond, musgravite
--- select[Item]: Enchanted Nulgath Nation House, Evolved Blood Orb, Evolved Hex Orb, Evolved Shadow Orb, Evolved Soulreaper Blade of Nulgath, Raw Dreadsaw, Iron Dreadsaw, Shadow Legacy of Nulgath, Shadow Legacy of Nulgath Helm, Shadow Legacy of Nulgath Hair, Yulgath's Inn
--- input[Quantity]: number, 1

-- Dirtlickers merge shop (1211 in archportal), ported from
-- Nation/MergeShops/DirtlickersMerge.cs. Costs come from the
-- shop row at runtime through lib.merge. The base Nulgath
-- Nation House is the 4779 turn-in exported by
-- bots/items/enchanted-nulgath-nation-house; Corpse Maker and
-- Overfiend Blade are choice rewards of quests 554 and 837,
-- farmed with their turn-in prep inline. Nation materials ride
-- Supplies and their dedicated farms, the way Skua's SH-Farm*
-- cases do.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Gem = require("bots.farm.nation.gem-of-nulgath")
local ArchfiendsFavor = require("bots.farm.nation.archfiends-favor")
local NationHouse = require("bots.items.enchanted-nulgath-nation-house")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function nationFarm(boss)
    return function(item, quant)
        if owned(item) >= quant then return true end
        local ok, err = Supplies.ensureMaterial(item, quant, boss or "Escherion")
        if not ok then return false, err end
        return true
    end
end

local function approvalFarm(item, quant)
    if owned(item) >= quant then return true end
    bot.drop.add({ "Nulgath's Approval", "Archfiend's Favor" })
    local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left", nil,
        item, quant, { timeout = false })
    if not ok then return false, err end
    return true
end

local function favorFarm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = ArchfiendsFavor.farm(quant)
    if not ok then return false, err end
    return true
end

local function uni13Farm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = Uni13.farmUni13(quant)
    if not ok then return false, err end
    return true
end

local function totemFarm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = Totem.farm(quant, {})
    if not ok then return false, err end
    return true
end

local function gemFarm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = Gem.farm(quant, {})
    if not ok then return false, err end
    return true
end

local function uni10Farm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = Supplies.spinFor(item, quant, "Escherion")
    if not ok then return false, err end
    return true
end

local function buyFarm(shopId, map, itemName)
    return function(item, quant)
        while owned(item) < quant do
            local ok, err = Shared.buyAndWait(shopId, map, itemName,
                quant - owned(item))
            if not ok then return false, err end
        end
        return true
    end
end

-- Farm a quest's choice reward: run prep steps (material
-- top-ups), accept, hunt the turn-in needs, turn in choosing
-- the item when it is one of the quest's picks.
local function questItemFarm(questId, preps, needs)
    return function(item, quant)
        bot.drop.add(item)
        while owned(item) < quant do
            for _, prep in ipairs(preps) do
                local ok, err = prep()
                if not ok then return false, err end
            end
            local q, err = Shared.acceptQuest(questId)
            if not q then
                return false, "quest " .. questId .. " did not accept: "
                    .. tostring(err)
            end
            for _, need in ipairs(needs) do
                local ok2, huntErr = Shared.huntItem(need.map, need,
                    { timeout = false, quest = q })
                if not ok2 then return false, huntErr end
            end
            local choice = nil
            local data = q.data()
            local choices = data and data.reward_items
                and data.reward_items.itemsC or {}
            for _, row in ipairs(choices) do
                if row.name == item then choice = item break end
            end
            local turned, turnErr = Shared.turnIn(q, { choice = choice })
            if not turned then
                return false, "quest " .. questId .. " turn-in failed: "
                    .. tostring(turnErr)
            end
        end
        return true
    end
end

local function uni13Prep(quant)
    return function() return Uni13.farmUni13(quant) end
end

local function matPrep(item, quant)
    return function()
        return Supplies.ensureMaterial(item, quant, "Escherion")
    end
end

local function houseFarm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = NationHouse.getNationHouse({ boss = "Escherion" })
    if not ok then return false, err end
    return owned(item) >= quant
end

local mats = nationFarm()

local Merge = require("lib.merge").create({
    label = "Dirtlickers Merge",
    shop = 1211,
    map = "archportal",
    defaultItem = "Iron Dreadsaw",
    ingredients = {
        ["Nulgath Nation House"] = { kind = "farm", farm = houseFarm },
        ["Pink Star Diamond of Nulgath"] = { kind = "farm",
            farm = buyFarm(1951, "tercessuinotlim",
                "Pink Star Diamond of Nulgath") },
        ["Musgravite of Nulgath"] = { kind = "hunt", map = "timelibrary",
            monster = "Ancient Chest" },
        ["Nulgath's Approval"] = { kind = "farm", farm = approvalFarm },
        ["Archfiend's Favor"] = { kind = "farm", farm = favorFarm },
        ["Diamond of Nulgath"] = { kind = "farm", farm = mats },
        ["Dark Crystal Shard"] = { kind = "farm", farm = mats },
        ["Tainted Gem"] = { kind = "farm", farm = mats },
        ["Gem of Nulgath"] = { kind = "farm", farm = gemFarm },
        ["Blood Gem of the Archfiend"] = { kind = "farm", farm = mats },
        ["Essence of Nulgath"] = { kind = "farm", farm = mats },
        ["Voucher of Nulgath"] = { kind = "farm", farm = mats },
        ["Voucher of Nulgath (non-mem)"] = { kind = "farm", farm = mats },
        ["Unidentified 13"] = { kind = "farm", farm = uni13Farm },
        ["Unidentified 10"] = { kind = "farm", farm = uni10Farm },
        ["Totem of Nulgath"] = { kind = "farm", farm = totemFarm },
        ["Hadean Onyx of Nulgath"] = { kind = "hunt",
            map = "tercessuinotlim", monster = "Shadow of Nulgath" },
        ["Letter from Asuka and Tendou"] = { kind = "hunt", map = "citadel",
            monster = "Burning Witch" },
        ["Chain of Nulgath"] = { kind = "hunt", map = "necrocavern",
            monster = "Shadow Dragon" },
        ["Yulgath's Hut"] = { kind = "hunt", map = "originul",
            monster = "Fiend Champion" },
        ["Corpse Maker of Nulgath"] = { kind = "farm",
            farm = questItemFarm(554, { uni13Prep(1) }, {
                { map = "evilwarnul", monster = "Undead Legend",
                    item = "Undead Legend Rune", qty = 1 },
            }) },
        ["Overfiend Blade of Nulgath"] = { kind = "farm",
            farm = questItemFarm(837, {
                matPrep("Diamond of Nulgath", 13),
                matPrep("Dark Crystal Shard", 50),
                matPrep("Tainted Gem", 50),
                matPrep("Voucher of Nulgath (non-mem)", 1),
                matPrep("Gem of Nulgath", 20),
                function() return Totem.farm(3, {}) end,
            }, {
                { map = "underworld", monster = "Undead Bruiser",
                    item = "Undead Bruiser Rune", qty = 1 },
            }) },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
