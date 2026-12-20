--- name: Void Paladin
--- keywords: void paladin, paladin class, deeper and deeper into darkness, void aura

-- Void Paladin, ported from Nation/Various/VoidPaladin.cs
-- (DeeperandDeeperintoDarkness): quest 5827, whose turn-in pays
-- the Void Paladin armor Prime Fiend's Grow the Fiend Shard
-- (9556) consumes. The mats are farmed after accepting, the way
-- Skua does: Diamond 25, Tainted Gem 40, non-member Voucher,
-- Gem 25, Dark Crystal Shard 40, Unidentified 13 x2, a Nulgath
-- Shaped Chocolate from the Citadel shop (44), and 2 Void
-- Auras (bots/farm/void-aura).

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "VoidPaladin"
local ARMOR = "Void Paladin"

local Shared = require("lib.shared")
local Class = require("lib.class")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local VoidAura = require("bots.farm.void-aura")

local function matStep(item, quant)
    return function()
        return Supplies.ensureMaterial(item, quant, "Escherion")
    end
end

local function acquire()
    if bot.inventory.owns(ARMOR) then
        print(LABEL .. ": already owned")
        return true
    end
    bot.drop.add(ARMOR)
    local ok, err = Class.runQuest(5827, {
        { run = matStep("Diamond of Nulgath", 25) },
        { run = matStep("Tainted Gem", 40) },
        { run = matStep("Voucher of Nulgath (non-mem)", 1) },
        { run = matStep("Gem of Nulgath", 25) },
        { run = matStep("Dark Crystal Shard", 40) },
        { run = function() return Uni13.farmUni13(2) end },
        { run = function()
            if bot.inventory.count(38316) >= 1 then return true end
            return Shared.buyAndWait(44, "citadel", 38316)
        end },
        { run = function()
            local auraOk, auraErr = VoidAura.farm(2, {})
            if not auraOk then return false, auraErr end
            return true
        end },
    })
    if not ok then return false, err end
    if not bot.inventory.owns(ARMOR)
        and not Shared.waitFor(ARMOR, 1, { timeout = 10000 }) then
        return false, ARMOR .. " did not arrive after quest 5827"
    end
    print(LABEL .. ": acquired")
    return true
end

M.getVoidPaladin = acquire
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
