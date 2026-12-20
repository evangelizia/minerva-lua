--- name: Void Spartan
--- keywords: void spartan, spartan, zee's red jasper, fiend cloak, pyrewatch

-- Void Spartan, ported from Nation/Various/VoidSpartan.cs
-- (GetSpartan): loop quest 5982 choosing the named reward (the
-- Void Spartan armor Prime Fiend's Grow the Fiend Shard (9556)
-- consumes) until it lands. Each cycle prepays Unidentified 13,
-- 5 Blood Gem and 10 Gem of Nulgath, advances slot 4055 for the
-- Jasper hunt (Zee's Red Jasper off Flame Soldier in
-- pyrewatch), tops gold to 500,000 for the Fiend Cloak of
-- Nulgath (tercessuinotlim shop 68), then turns in.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "VoidSpartan"
local QUEST = 5982

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local GoldFarm = require("bots.farm.gold-farm")

local function rewardId(name)
    local data = bot.quest(QUEST).data()
    local choices = data and data.reward_items
        and data.reward_items.itemsC or {}
    for _, row in ipairs(choices) do
        if row.name == name then return row.item_id end
    end
    return nil
end

local function acquire(target)
    target = target or "Void Spartan"
    if bot.inventory.owns(target) then
        print(LABEL .. ": already owned")
        return true
    end
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: " .. tostring(why)
    end
    local choice = rewardId(target)
    if not choice then
        return false, target .. " is not a quest " .. QUEST .. " reward"
    end
    bot.drop.add(target)
    bot.drop.add("Zee's Red Jasper")
    bot.drop.add("Fiend Cloak of Nulgath")

    while not bot.inventory.owns(target) do
        local accepted, acceptErr = Shared.acceptQuest(QUEST)
        if not accepted then
            return false, "quest " .. QUEST .. " did not accept: "
                .. tostring(acceptErr)
        end
        q = accepted

        local ok, err = Uni13.farmUni13(1)
        if not ok then return false, "Unidentified 13: " .. tostring(err) end
        ok, err = Supplies.ensureMaterial("Blood Gem of the Archfiend", 5, "Escherion")
        if not ok then return false, err end
        ok, err = Supplies.ensureMaterial("Gem of Nulgath", 10, "Escherion")
        if not ok then return false, err end

        local ucOk, ucErr = Shared.updateChain(4055)
        if not ucOk then return false, ucErr end

        ok, err = Shared.huntMonster("pyrewatch", "Flame Soldier",
            "Zee's Red Jasper", 1, { timeout = false, quest = q })
        if not ok then return false, "Zee's Red Jasper hunt failed: "
            .. tostring(err) end

        if (tonumber(engine.player.gold) or 0) < 500000 then
            GoldFarm.farm(500000)
        end
        if bot.inventory.count("Fiend Cloak of Nulgath") < 1 then
            local bought, buyErr = Shared.buyAndWait(68, "tercessuinotlim",
                "Fiend Cloak of Nulgath")
            if not bought then
                return false, "Fiend Cloak of Nulgath buy failed: "
                    .. tostring(buyErr)
            end
        end

        local turned, turnErr = Shared.turnIn(q, { choice = choice })
        if not turned then
            return false, "quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if not bot.inventory.owns(target) then
            Shared.waitFor(target, 1, { timeout = 10000 })
        end
    end
    print(LABEL .. ": acquired")
    return true
end

M.getVoidSpartan = acquire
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
