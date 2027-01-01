--- name: Sin of the Abyss
--- keywords: sin of the abyss, nulgath, ultra nulgath, merge, nation, nulgath insignia, sin of revontheus, blood gem of the archfiend, dark crystal shard, diamond of nulgath, gem of nulgath, tainted gem, totem of nulgath

-- Sin of the Abyss, ported from
-- Nation/Various/SinoftheAbyssMatsPreFarm[NoInsignia].cs in
-- refs/skua-scripts. It is a merge item in Nulgath's Merge Shop
-- (shop 2137 in ultranulgath): Blood Gem of the Archfiend x50,
-- Dark Crystal Shard x200, Diamond of Nulgath x500, Gem of
-- Nulgath x150, Nulgath Insignia x20, Sin of Revontheus (Sword)
-- x1, Tainted Gem x300 and Totem of Nulgath x50. Cross-checked
-- against the wiki (tools/aqw-wiki: Sin of the Abyss) and the
-- local merge shop harvest (mergeshops.json).
--
-- Sin of Revontheus (Sword) is merged in the same shop for
-- Nulgath Insignia x5, so from scratch the merge needs 25 Nulgath
-- Insignia. The Insignia are a gate, not a farm, matching Skua:
-- they come from the weekly Ultra Nulgath turn-in (quest 8692,
-- 5 per week), which no Minerva bot runs. A shortfall stops the
-- script with the held count and the weeks still missing, after
-- all the other materials have been stockpiled.
--
-- Reused instead of reimplemented: the Nation material farms
-- (bots/farm/nation/supplies, blood-gem, gem-of-nulgath,
-- totem-of-nulgath), the merge buy (lib/shared), and leveling
-- (bots/farm/leveling).
--
-- M.getSinOfTheAbyss(opts) is exported for scripts that need the
-- item; M.acquire is an alias.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local Supplies = require("bots.farm.nation.supplies")
local BloodGem = require("bots.farm.nation.blood-gem")
local Gem = require("bots.farm.nation.gem-of-nulgath")
local Totem = require("bots.farm.nation.totem-of-nulgath")

local LABEL = "Sin of the Abyss"
local ITEM = "Sin of the Abyss"
local REVONTHEUS = "Sin of Revontheus (Sword)"
local INSIGNIA = "Nulgath Insignia"
local SHOP = 2137
local SHOP_MAP = "ultranulgath"
local LEVEL = 80
local INSIGNIA_FOR_ITEM = 20
local INSIGNIA_FOR_REVONTHEUS = 5
local INSIGNIA_PER_WEEK = 5

local function ensureCarried(item, qty)
    qty = qty or 1
    if Shared.ensureBag(item, qty) then return true end
    return false, bot.inventory.count(item) .. "/" .. qty .. " " .. item
        .. " in the bag"
end

local function farmMaterial(item, qty, farm)
    if Shared.ensureBag(item, qty) then return true end
    print(LABEL .. ": farming " .. item .. " x" .. qty)
    local ok, err = farm(qty)
    if not ok then return false, item .. ": " .. tostring(err) end
    local bagged, bagErr = ensureCarried(item, qty)
    if not bagged then return false, item .. ": " .. tostring(bagErr) end
    return true
end

function M.getSinOfTheAbyss(opts)
    opts = opts or {}
    if bot.inventory.owns(ITEM) then
        print(LABEL .. ": already owned")
        return true
    end

    if (bot.player.level or 0) < LEVEL then
        local ok, err = Leveling.main(LEVEL)
        if not ok then
            return false, "level " .. LEVEL .. " not reached: " .. tostring(err)
        end
    end

    local hasRevontheus = Shared.ensureBag(REVONTHEUS, 1)
    local insigniaNeed = INSIGNIA_FOR_ITEM
    if not hasRevontheus then
        insigniaNeed = insigniaNeed + INSIGNIA_FOR_REVONTHEUS
    end

    local ok, err = farmMaterial("Tainted Gem", 300, function(qty)
        return Supplies.ensureMaterial("Tainted Gem", qty, "Escherion")
    end)
    if not ok then return false, err end
    ok, err = farmMaterial("Dark Crystal Shard", 200, function(qty)
        return Supplies.ensureMaterial("Dark Crystal Shard", qty, "Escherion")
    end)
    if not ok then return false, err end
    ok, err = farmMaterial("Diamond of Nulgath", 500, function(qty)
        return Supplies.ensureMaterial("Diamond of Nulgath", qty, "Escherion")
    end)
    if not ok then return false, err end
    ok, err = farmMaterial("Blood Gem of the Archfiend", 50, function(qty)
        return BloodGem.farm(qty)
    end)
    if not ok then return false, err end
    ok, err = farmMaterial("Gem of Nulgath", 150, function(qty)
        return Gem.farm(qty)
    end)
    if not ok then return false, err end
    ok, err = farmMaterial("Totem of Nulgath", 50, function(qty)
        return Totem.farm(qty)
    end)
    if not ok then return false, err end

    local insigniaOk, insigniaErr = ensureCarried(INSIGNIA, insigniaNeed)
    if not insigniaOk then
        local have = bot.inventory.count(INSIGNIA)
        local missing = math.max(0, insigniaNeed - have)
        local weeks = math.ceil(missing / INSIGNIA_PER_WEEK)
        return false, "need " .. insigniaNeed .. " " .. INSIGNIA
            .. ", holding " .. have
            .. "; Ultra Nulgath quest 8692 pays "
            .. INSIGNIA_PER_WEEK .. " per weekly turn-in (" .. weeks
            .. " more week(s)), then rerun ("
            .. tostring(insigniaErr) .. ")"
    end

    if not Shared.ensureBag(REVONTHEUS, 1) then
        print(LABEL .. ": merging " .. REVONTHEUS)
        local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP,
            REVONTHEUS, 1)
        if not bought then
            return false, REVONTHEUS .. " merge failed: " .. tostring(buyErr)
        end
        local bagged, bagErr = ensureCarried(REVONTHEUS, 1)
        if not bagged then
            return false, REVONTHEUS .. " did not arrive: " .. tostring(bagErr)
        end
    end

    print(LABEL .. ": merging " .. ITEM)
    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, ITEM, 1)
    if not bought then
        return false, ITEM .. " merge failed: " .. tostring(buyErr)
    end
    if not bot.inventory.owns(ITEM)
        and not Shared.waitFor(ITEM, 1, { timeout = 5000 }) then
        return false, ITEM .. " did not arrive after the merge"
    end
    print(LABEL .. ": acquired")
    return true
end

M.acquire = M.getSinOfTheAbyss

function M.main()
    local ok, err = M.getSinOfTheAbyss()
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
