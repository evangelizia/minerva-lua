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
-- through bots/farm/void-aura. Bright Aura is not taught
-- yet (the BLoD aura farm behind it is not ported).

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local VoidAura = require("bots.farm.void-aura")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function defenderDropFarm(item, quant)
    if owned(item) >= quant then return true end
    local q, err = Shared.acceptQuest(9215)
    if not q then
        print("TerminaTempleMerge: quest 9215 did not accept: "
            .. tostring(err))
        return false
    end
    bot.drop.add(item)
    local ok, huntErr = Shared.huntMonster("terminatemple",
        "Termina Defender", item, quant, { timeout = false, quest = q })
    if not ok then
        print("TerminaTempleMerge: hunt for " .. item .. " failed: "
            .. tostring(huntErr))
    end
    return ok
end

local function sigilFarm(item, quant)
    if owned(item) >= quant then return true end
    bot.drop.add(item)
    while owned(item) < quant do
        local q, err = Shared.acceptQuest(9215)
        if not q then
            print("TerminaTempleMerge: quest 9215 did not accept: "
                .. tostring(err))
            return false
        end
        local ok, huntErr = Shared.huntMonster("terminatemple",
            "Termina Defender", "Defender Sparred With", 8,
            { timeout = false, quest = q })
        if not ok then
            print("TerminaTempleMerge: hunt Defender Sparred With failed: "
                .. tostring(huntErr))
            return false
        end
        local turned, turnErr = Shared.turnIn(q, {
            register_rewards = true, choice = item })
        if not turned then
            print("TerminaTempleMerge: quest 9215 turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        q.waitChain()
    end
    return true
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
        ["Termina Sigil"] = { kind = "farm", farm = sigilFarm },
        ["Void Aura"] = { kind = "farm", farm = voidAuraFarm },
        ["Trace of Chaos"] = { map = "ultradrakath",
            monster = "Champion of Chaos" },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
