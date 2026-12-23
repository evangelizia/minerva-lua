--- name: Wrath of Nulgath
--- keywords: wrath of nulgath, wrath sword, darkwarnation, overfiend blade

-- Wrath of Nulgath, ported from Other/Weapons/
-- WrathofNulgath.cs (GetSword): the Dark War Legion + Nation
-- stories first (Skua's DoBoth), Overfiend Blade of Nulgath
-- through Juggernaut Items (837) via the Dirtlickers merge
-- module's ingredient farm, both vouchers, Unidentified 13,
-- 80 Tainted Gem, 60 Dark Crystal Shard and 100 Diamond, then
-- buy the sword at shop 2123 in darkwarnation. Prime Fiend's
-- The Fiend Shard's Demand (9558) consumes it.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "WrathOfNulgath"
local SWORD = "Wrath of Nulgath"

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Dirtlickers = require("bots.farm.merges.dirtlickers")
local DarkWarLegion = require("bots.story.legion.dark-war-legion")
local DarkWarNation = require("bots.story.legion.dark-war-nation")

local function sagaMain(module, label)
    local called, result = pcall(function() return module.main() end)
    if not called then
        return false, label .. " failed: " .. tostring(result)
    end
    if result == false then
        return false, label .. " did not complete"
    end
    return true
end

local function acquire(boss)
    if bot.inventory.owns(SWORD) then
        print(LABEL .. ": already owned")
        return true
    end
    boss = boss or "Escherion"

    local ok, err = sagaMain(DarkWarLegion, "Dark War Legion story")
    if not ok then return false, err end
    ok, err = sagaMain(DarkWarNation, "Dark War Nation story")
    if not ok then return false, err end

    -- Ownership anywhere counts: a banked or worn Overfiend is
    -- already had, so only farm Juggernaut Items (837) when no
    -- copy exists at all. A banked copy is drawn into the bag
    -- for the merge buy, and a worn one is unequipped there.
    local overfiend = "Overfiend Blade of Nulgath"
    if not bot.inventory.owns(overfiend) then
        local farmed = Dirtlickers.farmIngredient(overfiend, 1)
        if not farmed then
            return false, "Overfiend Blade of Nulgath farm failed"
        end
    end
    if bot.inventory.count(overfiend) < 1 then
        Shared.ensureBag(overfiend, 1)
    end
    if bot.inventory.count(overfiend) < 1
        and bot.inventory.count(overfiend, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(overfiend)
        if not ok then
            return false, "could not unequip " .. overfiend .. ": "
                .. tostring(err)
        end
    end

    ok, err = Supplies.ensureMaterial("Voucher of Nulgath (non-mem)", 1, boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Voucher of Nulgath", 1, boss)
    if not ok then return false, err end
    ok, err = Uni13.farmUni13(1)
    if not ok then return false, "Unidentified 13: " .. tostring(err) end
    ok, err = Supplies.ensureMaterial("Tainted Gem", 80, boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Dark Crystal Shard", 60, boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Diamond of Nulgath", 100, boss)
    if not ok then return false, err end

    local bought, buyErr = Shared.buyAndWait(2123, "darkwarnation", SWORD)
    if not bought then
        return false, SWORD .. " buy failed: " .. tostring(buyErr)
    end
    if not bot.inventory.owns(SWORD)
        and not Shared.waitFor(SWORD, 1, { timeout = 10000 }) then
        return false, SWORD .. " did not arrive after buying it"
    end
    print(LABEL .. ": acquired")
    return true
end

M.getWrathOfNulgath = acquire
M.acquire = acquire

function M.main()
    local ok, err = acquire()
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
