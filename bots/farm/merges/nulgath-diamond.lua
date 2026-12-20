--- name: Nulgath Diamond Merge
--- keywords: nulgath diamond merge, abyssal priest, storm knight, blood ranger, golden hanzo void, evilwarnul merge, oversoul, formal nation, warlord of nulgath
--- select[Item]: Abyssal Priest of Nulgath, Loyalty Blade of the Nation, Oversoul Witch of Nulgath, OverSoul Witch's Hat, Staff of Soul-Stealing, OverSoul Paladin, Bearded Axe of Nulgath, Dual Bearded Axe of Nulgath, Oversoul Dire Monk, OverSoul Cleric Cape, OverSoul Witch Cape, OverSoul Cleric Locks, OverSoul Dire Monk Head, OverSoul Paladin Head, Oversoul Cleric of Nulgath, Golden Hanzo Void Katana, Dual Golden Hanzo Void Katanas, Golden Hanzo Void, Golden Hanzo Void Mask, Golden Hanzo Void Horns, Golden Hanzo Katana Cape, Golden Hanzo Void Cape, Cyber Crystal Phoenix Blade, Blood Cloak, Horned Worshipper Face of Nulgath, Horned Worshipper Visage of Nulgath, War-Torn Memorabilia, Abyssal Star, Blood Ranger, Blood Ranger Sword and Sheath, Blood Ranger Bow, Blood Ranger Morph, Blood Ranger Cape, Blood Ranger Quiver, Storm Knight, Storm Knight Helm, Formal Nation Suit, Formal Nation Hair, Formal Nation Locks, Formal Nation Mask, Formal Nation Circlet, Formal Nation Morph, Formal Nation Visage, Formal Nation Mask Morph, Formal Nation Circlet Visage, Formal Nation Blade, Formal Nation Blades, Formal Nation Cane, Formal Nation Cane Sheath, Warlord of Nulgath Blade, Warlord of Nulgath Blades, Sin of the Warlord Cleaver, Sin of the Warlord Cleavers, Void Warmonger Armaments, Malakai's Katana Pet, Fiendish Arachnomancer's Whips, Fiendish Arachnomancer's Whip, Archfiend Arachnomancer's Claymores, Archfiend Arachnomancer's Claymore, Dual Balor's Hunger, Balor's Hunger, Arachnid Gestalt Cloak of Nulgath, Fiendish Arachnomancer Mask, Fiendish Arachnomancer
--- input[Quantity]: number, 1

-- Nulgath Diamond merge shop (456 in evilwarnul, the Golden
-- Hanzo Void shop), ported from
-- Nation/MergeShops/NulgathDiamondMerge.cs. Costs come from
-- the shop row at runtime through lib.merge; Nation materials
-- ride Supplies and their dedicated farms, the shop-bought
-- pieces (Cloak of Nulgath, Cool Head, Gold Star of Avarice)
-- ride buyAndWait in tercessuinotlim, and Crystal Phoenix Blade
-- is a choice reward of Juggernaut Items (837), farmed with
-- its turn-in prep inline the way the Dirtlickers module does
-- Overfiend Blade.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Gem = require("bots.farm.nation.gem-of-nulgath")
local ArchfiendsFavor = require("bots.farm.nation.archfiends-favor")
local MineCrafting = require("lib.minecrafting")
local NDW = require("bots.farm.nation.nulgath-demands-work")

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

local function ironFarm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = MineCrafting.ensure("Iron", quant)
    if not ok then return false, err end
    return true
end

local function uni27Farm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = NDW.uni27("Escherion")
    if not ok then return false, err end
    return owned(item) >= quant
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

local function spinFarm(itemName)
    return function(item, quant)
        if owned(item) >= quant then return true end
        local ok, err = Supplies.spinFor(itemName, quant, "Escherion")
        if not ok then return false, err end
        return true
    end
end

-- Crystal Phoenix Blade of Nulgath: Juggernaut Items (837)
-- choice reward, prep inline like Overfiend in Dirtlickers.
local function crystalPhoenixFarm(item, quant)
    bot.drop.add(item)
    while owned(item) < quant do
        local preps = {
            function()
                return Supplies.ensureMaterial("Diamond of Nulgath", 13, "Escherion")
            end,
            function()
                return Supplies.ensureMaterial("Dark Crystal Shard", 50, "Escherion")
            end,
            function()
                return Supplies.ensureMaterial("Tainted Gem", 50, "Escherion")
            end,
            function()
                return Supplies.ensureMaterial("Voucher of Nulgath (non-mem)", 1, "Escherion")
            end,
            function()
                return Supplies.ensureMaterial("Gem of Nulgath", 20, "Escherion")
            end,
            function() return Totem.farm(3, {}) end,
        }
        for _, prep in ipairs(preps) do
            local ok, err = prep()
            if not ok then return false, err end
        end
        local q, err = Shared.acceptQuest(837)
        if not q then
            return false, "quest 837 did not accept: " .. tostring(err)
        end
        local ok, huntErr = Shared.huntItem("underworld", {
            map = "underworld", monster = "Undead Bruiser",
            item = "Undead Bruiser Rune", qty = 1,
        }, { timeout = false, quest = q })
        if not ok then return false, huntErr end
        local turned, turnErr = Shared.turnIn(q, { choice = item })
        if not turned then
            return false, "quest 837 turn-in failed: " .. tostring(turnErr)
        end
    end
    return true
end

local mats = nationFarm()

local Merge = require("lib.merge").create({
    label = "Nulgath Diamond Merge",
    shop = 456,
    map = "evilwarnul",
    defaultItem = "Abyssal Priest of Nulgath",
    ingredients = {
        ["Diamond of Nulgath"] = { kind = "farm", farm = mats },
        ["Tainted Gem"] = { kind = "farm", farm = mats },
        ["Dark Crystal Shard"] = { kind = "farm", farm = mats },
        ["Gem of Nulgath"] = { kind = "farm", farm = gemFarm },
        ["Blood Gem of the Archfiend"] = { kind = "farm", farm = mats },
        ["Voucher of Nulgath (non-mem)"] = { kind = "farm", farm = mats },
        ["Archfiend's Favor"] = { kind = "farm", farm = favorFarm },
        ["Nulgath's Approval"] = { kind = "farm", farm = approvalFarm },
        ["Unidentified 13"] = { kind = "farm", farm = uni13Farm },
        ["Unidentified 27"] = { kind = "farm", farm = uni27Farm },
        ["Totem of Nulgath"] = { kind = "farm", farm = totemFarm },
        ["Iron"] = { kind = "farm", farm = ironFarm },
        ["Taro's Manslayer"] = { kind = "hunt", map = "tercessuinotlim",
            monster = "Taro Blademaster" },
        ["Blade of Holy Might"] = { kind = "hunt", map = "northlands",
            monster = "Aisha's Drake" },
        ["Bone Dust"] = { kind = "hunt", map = "battleunderb",
            cell = "Enter", pad = "Spawn" },
        ["Cloak of Nulgath"] = { kind = "farm",
            farm = buyFarm(4667, "tercessuinotlim", "Cloak of Nulgath") },
        ["Staff of Imp Fire"] = { kind = "hunt", map = "bludrut2",
            monster = "Fire Elemental" },
        ["Cool Head"] = { kind = "farm",
            farm = buyFarm(4826, "tercessuinotlim", "Cool Head") },
        ["Primal Dread Fang"] = { kind = "farm",
            farm = spinFarm("Primal Dread Fang") },
        ["Random Weapon of Nulgath"] = { kind = "farm",
            farm = spinFarm("Random Weapon of Nulgath") },
        ["Gold Star of Avarice"] = { kind = "farm",
            farm = buyFarm(1951, "tercessuinotlim", "Gold Star of Avarice") },
        ["Crystal Phoenix Blade of Nulgath"] = { kind = "farm",
            farm = crystalPhoenixFarm },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
