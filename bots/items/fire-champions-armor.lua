--- name: Fire Champion's Armor
--- keywords: fire champion's armor, fire champions armor, fca, wartraining, polished dragonslayer, warfury emblem, flame-forged metal, void scale, dragon scale, hero's valiance

-- Fire Champion's Armor, ported from Other/Armor/FireChampionsArmor.cs:
-- the wartraining merge (shop 2035) that Hero's Valiance (8741) needs
-- to accept. Polished DragonSlayer first (Warfury Emblem 30, Enchanted
-- Scale 30, Dragon Scale 30, plus its 1,000,000 gold row price), then
-- the armor merge: Polished DragonSlayer, Warfury Emblem 60, Gold
-- Voucher 500k x50, Enchanted Scale 125, Flame-Forged Metal 10 and
-- Void Scale 13, cross-checked on the wiki item pages.
--
-- Reused instead of reimplemented: the Galanoth chain and Dragonslayer
-- buy (bots/class/dragonslayer), its rank-up (bots/farm/rank-up-class),
-- Enchanted Scales (Dragonslayer General's ensureScales), the Tyndarius
-- story and the 8204 cycle for Warfury Emblems, the 6975 cycle for
-- Flame-Forged Metal, and gold vouchers (lib.gold-voucher). The voucher
-- step runs before the long farms so a short balance fails fast
-- (50 x 500k is 25M gold; there is no gold farm here).
--
-- Not ported, matching the other ports: Skua's Farm/Solo class swaps
-- (fights use the equipped class, so bring a solo-capable one for
-- ArchFiend DragonLord).

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "FireChampionsArmor"

local Shared = require("lib.shared")
local Dragonslayer = require("bots.class.dragonslayer")
local DragonslayerGeneral = require("bots.class.dragonslayer-general")
local RankUp = require("bots.farm.rank-up-class")
local Tyndarius = require("bots.story.shadows-of-war.15-tyndarius")
local Voucher = require("lib.gold-voucher")

local ARMOR_ID = 62570
local POLISHED_ID = 58462
local RANK_10_CP = 302500
local SHOP = 2035
local MAP = "wartraining"
local EMBLEM = "Warfury Emblem"
local FLAME_METAL = "Flame-Forged Metal"
local VOUCHER_NAME = "Gold Voucher 500k"
local VOUCHER_QTY = 50

local tyndariusDone = false

local function ensureTyndarius()
    if tyndariusDone then return true end
    local called, result = pcall(function() return Tyndarius.main() end)
    if not called then
        return false, "Tyndarius story failed: " .. tostring(result)
    end
    tyndariusDone = true
    return result ~= false
end

local function ensureEmblems(quant)
    if bot.inventory.count(EMBLEM) >= quant then return true end
    local ok, err = ensureTyndarius()
    if not ok then return false, err end
    Shared.withdrawBank(EMBLEM)
    ok, err = Shared.cycleQuest(8204, EMBLEM, quant, nil, function()
        return Shared.huntMonster(MAP, "Warfury Soldier", "Warfury Training",
            30, { timeout = false })
    end)
    if not ok then
        return false, "Warfury Emblem farm failed: " .. tostring(err)
    end
    return true
end

local function ensureFlameForgedMetal(quant)
    if bot.inventory.count(FLAME_METAL) >= quant then return true end
    Shared.withdrawBank(FLAME_METAL)
    local ok, err = Shared.cycleQuest(6975, FLAME_METAL, quant, nil, function()
        return Shared.huntMonster("underworld", "Frozen Pyromancer",
            "Stolen Flame", 1, { timeout = false })
    end)
    if not ok then
        return false, "Flame-Forged Metal farm failed: " .. tostring(err)
    end
    return true
end

local function ensureVoidScale(quant)
    if bot.inventory.count("Void Scale") >= quant then return true end
    Shared.withdrawBank("Void Scale")
    bot.drop.add("Void Scale")
    print(LABEL .. ": farming " .. quant
        .. " Void Scale off ArchFiend DragonLord")
    local ok, err = Shared.huntMonster("underlair", "ArchFiend DragonLord",
        "Void Scale", quant, { timeout = false })
    if not ok then
        return false, "Void Scale hunt failed: " .. tostring(err)
    end
    return true
end

local function ensureDragonScales()
    if bot.inventory.count(11475) >= 30 then return true end
    Shared.withdrawBank(11475)
    bot.drop.add(11475)
    print(LABEL .. ": farming 30 Dragon Scale in lair")
    -- Skua hunts KillMonster("lair", "Hole", "Center", "*"): cell Hole,
    -- pad Center, any monster in the cell.
    local ok, err = Shared.huntInCell("lair", "Hole", "Center", nil, 11475, 30,
        { timeout = false })
    if not ok then
        return false, "Dragon Scale hunt failed: " .. tostring(err)
    end
    return true
end

local function ensurePolished()
    if bot.inventory.owns(POLISHED_ID) then return true end
    if not Dragonslayer.main() then
        return false, "Dragonslayer unlock failed"
    end
    -- A class item's stack quantity is its class points, so a rank 10
    -- Dragonslayer reads straight off the bag: skip the rank-up (and its
    -- equip) entirely.
    local dragonslayerCp = bot.inventory.count("Dragonslayer")
    if dragonslayerCp >= RANK_10_CP then
        print(LABEL .. ": Dragonslayer already rank 10 (" .. dragonslayerCp
            .. " CP), not equipping it")
    elseif not RankUp.rankUpClass("Dragonslayer", { label = LABEL }) then
        return false, "Dragonslayer rank-up failed"
    end
    local ok, err = ensureEmblems(30)
    if not ok then return false, err end
    if not DragonslayerGeneral.ensureScales(30) then
        return false, "Enchanted Scale farm failed"
    end
    ok, err = ensureDragonScales()
    if not ok then return false, err end
    ok, err = Shared.buyAndWait(SHOP, MAP, "Polished DragonSlayer")
    if not ok then
        return false, "Polished DragonSlayer buy failed: " .. tostring(err)
    end
    return true
end

function M.getFireChampionsArmor()
    if bot.inventory.owns(ARMOR_ID) then
        print(LABEL .. ": already owned")
        return true
    end

    local ok, err = ensurePolished()
    if not ok then return false, err end

    ok, err = Voucher.buy("500k", VOUCHER_QTY)
    if not ok then
        return false, "Gold Voucher 500k: " .. tostring(err)
    end

    if not DragonslayerGeneral.ensureScales(125) then
        return false, "Enchanted Scale farm failed"
    end
    ok, err = ensureEmblems(60)
    if not ok then return false, err end
    ok, err = ensureFlameForgedMetal(10)
    if not ok then return false, err end
    ok, err = ensureVoidScale(13)
    if not ok then return false, err end

    Shared.ensureBag(VOUCHER_NAME, VOUCHER_QTY)
    ok, err = Shared.buyAndWait(SHOP, MAP, "Fire Champion's Armor")
    if not ok then
        return false, "Fire Champion's Armor buy failed: " .. tostring(err)
    end
    print(LABEL .. ": acquired")
    return true
end

M.acquire = M.getFireChampionsArmor

function M.main()
    local ok, err = M.getFireChampionsArmor()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
