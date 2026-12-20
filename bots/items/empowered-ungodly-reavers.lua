--- name: Empowered Ungodly Reavers
--- keywords: empowered ungodly reavers, ungodly reavers of nulgath, empowered, nulgath, ultranulgath, tercessuinotlim, insignia, 8694

-- Empowered Ungodly Reavers, ported from the Ungodly Reavers
-- case of Ultrasv3/Weapons/EmpoweredNationItem.cs. Quest 8694
-- in ultranulgath: must be level 95 and hold Ungodly Reavers
-- of Nulgath to accept (the plain reavers themselves come
-- from Juggernaut Items of Nulgath, quest 837 choice 4939;
-- that farm is not ported here, so a missing pair stops the
-- script, as in Skua). Turn-in, cross-checked against the
-- wiki: Tainted Gem x200, Dark Crystal Shard x100, Diamond of
-- Nulgath x400, Voucher of Nulgath (non-mem) x1, Totem of
-- Nulgath x30, Gem of Nulgath x80 and Nulgath Insignia x25.
-- Insignia pays 5 per weekly Ultra Nulgath kill ('Nulgath,
-- the Archfiend'), so 25 held is a gate, not a farm, again as
-- in Skua. The nation mats go through Supplies.ensureMaterial
-- (Swindle's Return, then the New Worlds pet quest, then
-- Supplies spinning: Skua's FarmTaintedGem/FarmDarkCrystalShard/
-- FarmDiamondofNulgath/FarmVoucher order), Totems through
-- bots/farm/nation/totem-of-nulgath and Gems through
-- bots/farm/nation/gem-of-nulgath.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local Supplies = require("bots.farm.nation.supplies")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Gem = require("bots.farm.nation.gem-of-nulgath")

local LABEL = "EmpoweredUngodlyReavers"
local EMPOWERED = "Empowered Ungodly Reavers"
local REAVERS = "Ungodly Reavers of Nulgath"
local INSIGNIA = "Nulgath Insignia"
local INSIGNIA_QTY = 25
local QUEST = 8694
local LEVEL = 95

local function owns(item)
    return bot.inventory.owns(item)
end

local function farmMaterial(item, qty)
    local ok, err = Supplies.ensureMaterial(item, qty, "Escherion")
    if not ok then
        print(LABEL .. ": " .. item .. " farm failed: " .. tostring(err))
        return false
    end
    return true
end

function M.getEmpoweredUngodlyReavers()
    if owns(EMPOWERED) then
        print(LABEL .. ": " .. EMPOWERED .. " already owned")
        return true
    end
    if not owns(REAVERS) then
        print(LABEL .. ": missing " .. REAVERS .. " (Juggernaut Items of"
            .. " Nulgath, quest 837); get the plain reavers first,"
            .. " then rerun")
        return false
    end
    Shared.ensureBag(REAVERS, 1)
    if not Shared.ensureBag(INSIGNIA, INSIGNIA_QTY) then
        print(LABEL .. ": need " .. INSIGNIA_QTY .. " " .. INSIGNIA
            .. ", holding " .. bot.inventory.count(INSIGNIA)
            .. "; insignia pays 5 per weekly Ultra Nulgath kill,"
            .. " so farm those first, then rerun")
        return false
    end
    if not Leveling.farm(LEVEL) then
        print(LABEL .. ": level " .. LEVEL .. " not reached")
        return false
    end

    print(LABEL .. ": farming " .. EMPOWERED)
    local q, acceptErr = Shared.acceptQuest(QUEST)
    if not q then
        print(LABEL .. ": quest " .. QUEST .. " did not accept: "
            .. tostring(acceptErr))
        return false
    end
    if not farmMaterial("Tainted Gem", 200) then return false end
    if not farmMaterial("Dark Crystal Shard", 100) then return false end
    if not farmMaterial("Diamond of Nulgath", 400) then return false end
    if not farmMaterial("Voucher of Nulgath (non-mem)", 1) then return false end
    local farmed, farmErr = Totem.farm(30)
    if not farmed then
        print(LABEL .. ": Totem of Nulgath farm failed: " .. tostring(farmErr))
        return false
    end
    farmed, farmErr = Gem.farm(80)
    if not farmed then
        print(LABEL .. ": Gem of Nulgath farm failed: " .. tostring(farmErr))
        return false
    end

    local turned, turnErr = Shared.turnIn(q, {
        choice = EMPOWERED, register_rewards = true })
    if not turned then
        print(LABEL .. ": quest " .. QUEST .. " turn-in failed: "
            .. tostring(turnErr))
        return false
    end
    if not owns(EMPOWERED) then
        if not Shared.waitFor(EMPOWERED, 1, { timeout = 5000 }) then
            print(LABEL .. ": " .. EMPOWERED .. " did not arrive after quest "
                .. QUEST)
            return false
        end
    end
    print(LABEL .. ": acquired")
    return true
end

function M.main()
    return M.getEmpoweredUngodlyReavers()
end

if IS_MAIN then
    M.main()
end

return M
