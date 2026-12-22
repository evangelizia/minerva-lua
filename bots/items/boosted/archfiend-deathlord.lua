--- name: Archfiend DeathLord
--- keywords: archfiend deathlord, archfiend death lord, deathlord armor, 7900

-- Archfiend DeathLord armor, ported from
-- Nation/Various/ArchfiendDeathLord.cs (GetArm with the
-- Archfiend DeathLord choice): the Fiendshard story first
-- (Skua's Fiendshard_QuestlineP1; our fiendshard module runs
-- the full 7892-7898 line), then loop quest 7900 choosing
-- item 54366 until it lands. Each cycle prepays 20 Blood Gem,
-- 5 Unidentified 13, 3 Totem, a non-member Voucher, 150
-- Diamond, 50 Gem and 10 Unidentified 34. 7900 shares slot
-- 387's value 16 with 7898/7899, so the loop accepts and turns
-- in manually instead of trusting chain completion.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "ArchfiendDeathLord"
local ARMOR = "Archfiend DeathLord"
local ARMOR_ID = 54366
local QUEST = 7900

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Uni34 = require("bots.farm.nation.unidentified-34")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Gem = require("bots.farm.nation.gem-of-nulgath")
local Fiendshard = require("bots.story.nation.fiendshard")

local function prepCycle(boss)
    local ok, err = Supplies.ensureMaterial(
        "Blood Gem of the Archfiend", 20, boss)
    if not ok then return false, err end
    ok, err = Uni13.farmUni13(5)
    if not ok then return false, "Unidentified 13: " .. tostring(err) end
    ok, err = Totem.farm(3, {})
    if not ok then return false, "Totem of Nulgath: " .. tostring(err) end
    ok, err = Supplies.ensureMaterial("Voucher of Nulgath (non-mem)", 1, boss)
    if not ok then return false, err end
    ok, err = Supplies.ensureMaterial("Diamond of Nulgath", 150, boss)
    if not ok then return false, err end
    ok, err = Gem.farm(50, {})
    if not ok then return false, "Gem of Nulgath: " .. tostring(err) end
    ok, err = Uni34.farmUni34(10, { boss = boss })
    if not ok then return false, "Unidentified 34: " .. tostring(err) end
    return true
end

local function acquire(boss)
    if bot.inventory.owns(ARMOR_ID) then
        print(LABEL .. ": already owned")
        return true
    end
    boss = boss or "Escherion"

    local called, result = pcall(function() return Fiendshard.main() end)
    if not called then
        return false, "Fiendshard story failed: " .. tostring(result)
    end
    if result == false then
        return false, "Fiendshard story did not complete"
    end

    bot.drop.add(ARMOR_ID)
    while not bot.inventory.owns(ARMOR_ID) do
        local ok, err = prepCycle(boss)
        if not ok then return false, err end
        local q, acceptErr = Shared.acceptQuest(QUEST)
        if not q then
            return false, "quest " .. QUEST .. " did not accept: "
                .. tostring(acceptErr)
        end
        local turned, turnErr = Shared.turnIn(q, { choice = ARMOR_ID })
        if not turned then
            return false, "quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if not bot.inventory.owns(ARMOR_ID) then
            Shared.waitFor(ARMOR_ID, 1, { timeout = 10000 })
        end
    end
    print(LABEL .. ": acquired")
    return true
end

M.getArchfiendDeathLord = acquire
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
