--- name: Dilligas Merge
--- keywords: dilligas merge, ancient shogun armor, crypt soldier, crypt knight, crypt samurai, crypt rogue, skullborne
--- select[Item]: Skullborne Sword, Crypt Soldier, Crypt Soldier Sword and Shield, Crypt Soldier Helmet, Crypt Rogue, Crypt Rogue BackBlade, Crypt Rogue BackBlades, Crypt Rogue Helmet, Crypt Knight, Crypt Knight Sword, Crypt Knight Swords, Crypt Knight Helm, Crypt Samurai, Crypt Samurai Blades, Crypt Samurai Blade, Crypt Samurai Helmet, Ancient Shogun Armor, Ancient Shogun Katana And Sheath, Ancient Shogun Katanas, Ancient Shogun Katana, Ancient Shogun Sheathed Katana, Ancient Shogun Helm, Ancient Shogun Back Arms
--- input[Quantity]: number, 1

-- Dilligas merge shop (465 in evilwarnul), ported from
-- Nation/MergeShops/DilligasMerge.cs. Costs come from the shop
-- row at runtime through lib.merge; every taught ingredient is
-- a Nation material through Supplies (Skua's SH-Farm* cases),
-- plus Totem and Archfiend's Favor from their own farms.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local ArchfiendsFavor = require("bots.farm.nation.archfiends-favor")

local function nationFarm(boss)
    return function(item, quant)
        if bot.inventory.count(item) >= quant then return true end
        local ok, err = Supplies.ensureMaterial(item, quant, boss or "Escherion")
        if not ok then return false, err end
        return true
    end
end

local function approvalFarm(item, quant)
    if bot.inventory.count(item) >= quant then return true end
    bot.drop.add({ "Nulgath's Approval", "Archfiend's Favor" })
    local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left", nil,
        item, quant, { timeout = false })
    if not ok then return false, err end
    return true
end

local function favorFarm(item, quant)
    if bot.inventory.count(item) >= quant then return true end
    local ok, err = ArchfiendsFavor.farm(quant)
    if not ok then return false, err end
    return true
end

local function totemFarm(item, quant)
    if bot.inventory.count(item) >= quant then return true end
    local ok, err = Totem.farm(quant, {})
    if not ok then return false, err end
    return true
end

local mats = nationFarm()

local Merge = require("lib.merge").create({
    label = "Dilligas Merge",
    shop = 465,
    map = "evilwarnul",
    defaultItem = "Ancient Shogun Armor",
    ingredients = {
        ["Diamond of Nulgath"] = { kind = "farm", farm = mats },
        ["Tainted Gem"] = { kind = "farm", farm = mats },
        ["Dark Crystal Shard"] = { kind = "farm", farm = mats },
        ["Gem of Nulgath"] = { kind = "farm", farm = mats },
        ["Blood Gem of the Archfiend"] = { kind = "farm", farm = mats },
        ["Totem of Nulgath"] = { kind = "farm", farm = totemFarm },
        ["Archfiend's Favor"] = { kind = "farm", farm = favorFarm },
        ["Nulgath's Approval"] = { kind = "farm", farm = approvalFarm },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
