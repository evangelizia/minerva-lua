--- name: Termina Temple Merge
--- keywords: termina temple, merge, battle cleric of the dragon, dragonlord, termina sigil, bright aura, void aura
--- select[Item]: Dragonlord of Good, Golden Dragonlord's Helmet, Royal Dragonlord's Wrap, Golden Dragonlord's Blade, Dragonlord of Evil, Tyrannical Dragonlord's Helmet, Tyrannical Dragonlord's Wrap, Tyrannical Dragonlord's Doomblade, Dragonlord of Chaos, Chaorrupted Dragonlord's Helmet, Chaorrupted Dragonlord's Wrap, Chaorrupted Dragonblade, Battle Cleric of the Dragon, Battle Cleric's Helm, Battle Cleric's Bright Cloak, Battle Cleric's Bright Accoutrements, Chaos Gaze Scythe, Empire's Origin Scythe, Justified Victory Scythe
--- input[Quantity]: number, 1

-- Termina Temple merge shop (2259 in terminatemple), a port
-- of Other/MergeShops/TerminaTempleMerge.cs. Costs come
-- from the shop row at runtime through lib.merge. The
-- DragonGuard pieces drop off Termina Defenders while
-- quest 9215 (Good Company) is accepted; Termina Sigils
-- are its turn-in reward (x2). Trace of Chaos drops off
-- Champion of Chaos in ultradrakath; Void Aura farms
-- through bots/farm/void-aura; Gold Voucher 25k is bought
-- with held gold. Bright Aura is not taught yet (the BLoD
-- aura farm behind it is not ported).

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local VoidAura = require("bots.farm.void-aura")
local GoodCompany = require("bots.farm.materials.good-company")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function defenderDropFarm(item, quant)
    if owned(item) >= quant then return true end
    bot.drop.add(item)
    -- 9215 can turn in mid-hunt: Defender Sparred With fills to 8/8
    -- while the defenders are killed for this drop, and the hunt ends
    -- with the quest gone. Re-accept and resume instead of failing the
    -- ingredient; the drop is gated on the quest being accepted again.
    for _ = 1, 10 do
        if owned(item) >= quant then return true end
        local q, err = Shared.acceptQuest(9215)
        if not q then
            print("TerminaTempleMerge: quest 9215 did not accept: "
                .. tostring(err))
            return false
        end
        local ok, huntErr = Shared.huntMonster("terminatemple",
            "Termina Defender", item, quant, { timeout = false, quest = q })
        if ok then return true end
        if q.isAccepted() then
            print("TerminaTempleMerge: hunt for " .. item .. " failed: "
                .. tostring(huntErr))
            return false
        end
    end
    print("TerminaTempleMerge: hunt for " .. item
        .. " failed: quest 9215 keeps turning in mid-hunt")
    return false
end

local function voidAuraFarm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = VoidAura.farm(quant)
    if not ok then
        print("TerminaTempleMerge: farming Void Aura failed: "
            .. tostring(err))
    end
    return ok
end

local Merge = require("lib.merge").create({
    label = "Termina Temple Merge",
    shop = 2259,
    map = "terminatemple",
    defaultItem = "Battle Cleric of the Dragon",
    ingredients = {
        ["Bright Dragon Shield"] = { kind = "farm", farm = defenderDropFarm },
        ["Battle Cleric's Draconic Spear"] = { kind = "farm",
            farm = defenderDropFarm },
        ["DragonGuard Badge"] = { kind = "farm", farm = defenderDropFarm },
        ["Termina Sigil"] = { kind = "farm", farm = GoodCompany.farm },
        ["Void Aura"] = { kind = "farm", farm = voidAuraFarm },
        ["Gold Voucher 25k"] = { kind = "voucher", size = "25k" },
        ["Trace of Chaos"] = { map = "ultradrakath",
            monster = "Champion of Chaos" },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
