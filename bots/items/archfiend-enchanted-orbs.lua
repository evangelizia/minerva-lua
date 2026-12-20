--- name: Archfiend Enchanted Orbs
--- keywords: archfiend enchanted orbs, enchanted orbs, hollowborn trading, fresh soul, unidentified 25, unidentified 36

-- Archfiend Enchanted Orbs, ported from
-- Hollowborn/TradingandStuff(single).cs
-- (ArchFiendEnchantedOrbs, the variant Prime Fiend Shard calls):
-- Fresh Souls first (quest 7293 cycles in citadel, which also
-- pay Unidentified 36), then Unidentified 25 through shop 1951
-- (Unmoulded Fiend Essence bought first, 15M gold topped up),
-- Unidentified 13, 150 Diamond, 10 Blood Gem and a non-member
-- Voucher, then buy the orbs at shop 1820. Prime Fiend's
-- Evolve the Fiend Shard (9557) consumes one pair.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "ArchFiendEnchantedOrbs"
local ORBS = "ArchFiend Enchanted Orbs"

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Leveling = require("bots.farm.leveling")
local GoldFarm = require("bots.farm.gold-farm")

local function freshSouls()
    if bot.inventory.count("Unidentified 36") >= 1
        and bot.inventory.count("Fresh Soul") >= 100 then
        return true
    end
    if not Leveling.farm(50) then
        return false, "level did not reach 50"
    end
    bot.drop.add("Fresh Soul")
    bot.drop.add("Unidentified 36")
    local ok, err = Shared.cycleQuest(7293, "Fresh Soul", 100, nil, function()
        return Shared.huntMonster("citadel", "Inquisitor Guard",
            "Fresh Soul?", 10,
            { timeout = false, quest = bot.quest(7293) })
    end)
    if not ok then return false, err end
    return true
end

local function acquire(boss)
    if bot.inventory.owns(ORBS) then
        print(LABEL .. ": already owned")
        return true
    end
    boss = boss or "Escherion"

    local ok, err = freshSouls()
    if not ok then return false, err end

    if bot.inventory.count("Unidentified 25") < 1 then
        if (tonumber(engine.player.gold) or 0) < 15000000 then
            GoldFarm.farm(15000000)
        end
        local bought, buyErr = Shared.buyAndWait(1951, "tercessuinotlim",
            "Unmoulded Fiend Essence")
        if not bought then
            return false, "Unmoulded Fiend Essence buy failed: "
                .. tostring(buyErr)
        end
        bought, buyErr = Shared.buyAndWait(1951, "tercessuinotlim",
            "Unidentified 25")
        if not bought then
            return false, "Unidentified 25 buy failed: " .. tostring(buyErr)
        end
    end

    ok, err = Uni13.farmUni13(1)
    if not ok then return false, "Unidentified 13: " .. tostring(err) end
    ok, err = Supplies.ensureMaterial("Diamond of Nulgath", 150, boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Blood Gem of the Archfiend", 10, boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Voucher of Nulgath (non-mem)", 1, boss)
    if not ok then return false, err end

    local bought, buyErr = Shared.buyAndWait(1820, "tercessuinotlim", ORBS)
    if not bought then
        return false, ORBS .. " buy failed: " .. tostring(buyErr)
    end
    if not bot.inventory.owns(ORBS)
        and not Shared.waitFor(ORBS, 1, { timeout = 10000 }) then
        return false, ORBS .. " did not arrive after buying it"
    end
    print(LABEL .. ": acquired")
    return true
end

M.getArchfiendEnchantedOrbs = acquire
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
