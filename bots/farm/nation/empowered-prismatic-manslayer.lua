--- name: Empowered Prismatic Manslayer
--- keywords: empowered prismatic manslayer, empowered prismatic manslayers, 8697, taro, manslayer, nulgath insignia, ultra nulgath
--- select[Weapon]: Empowered Prismatic Manslayers, Empowered Prismatic Manslayer

-- Empowered Prismatic Manslayer(s), ported from
-- Ultrasv3/Weapons/EmpoweredNationItem.cs (the Manslayer cases):
-- quest 8697 at Ultra Nulgath empowers Taro's Prismatic
-- Manslayer(s) into the Empowered versions (+51% damage to
-- monsters) for Tainted Gem x400, Dark Crystal Shard x250,
-- Diamond of Nulgath x600, Gem of Nulgath x150, Blood Gem of
-- the Archfiend x70 and Nulgath Insignia x25 (quantities read
-- from the quest definition at runtime). The base weapon
-- (Taro's Prismatic Manslayer or Taro's Dual Prismatic
-- Manslayers, rewards of A Test of Temptation) and the 25
-- Insignias must already be held, as in Skua; the script stops
-- with that reason instead of guessing a farm for either.
-- Level 95 is required to accept, farmed first when short.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "EmpoweredPrismaticManslayer"
local QUEST = 8697
local LEVEL = 95
local INSIGNIA = "Nulgath Insignia"
local INSIGNIA_QTY = 25

local Shared = require("lib.shared")
local Class = require("lib.class")
local Leveling = require("bots.farm.leveling")
local Supplies = require("bots.farm.nation.supplies")

local WEAPONS = {
    ["Empowered Prismatic Manslayer"] = {
        itemId = 70445, base = "Taro's Prismatic Manslayer",
    },
    ["Empowered Prismatic Manslayers"] = {
        itemId = 70446, base = "Taro's Dual Prismatic Manslayers",
    },
}

local function total(item)
    bot.inventory.ensureBank()
    return bot.inventory.count(item)
        + bot.inventory.count(item, "bank")
        + bot.inventory.count(item, "house")
end

local function input(name, fallback)
    local value = MINERVA.inputs and MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function acquire(choiceName)
    local spec = WEAPONS[choiceName]
    if not spec then
        return false, "unknown weapon " .. tostring(choiceName)
    end
    if bot.inventory.owns(spec.itemId) then
        print(LABEL .. ": already owned")
        return true
    end
    local bagged, bagErr = Shared.ensureBag(spec.base, 1)
    if not bagged then
        return false, "missing base weapon " .. spec.base
            .. " (reward of A Test of Temptation): " .. tostring(bagErr)
    end
    if total(INSIGNIA) < INSIGNIA_QTY then
        return false, "need " .. INSIGNIA_QTY .. " " .. INSIGNIA
            .. ", holding " .. total(INSIGNIA) .. " (bring them first)"
    end
    bot.drop.add(choiceName)
    if not Leveling.farm(LEVEL) then
        return false, "level " .. LEVEL .. " required for quest " .. QUEST
    end

    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: " .. tostring(why)
    end
    local steps = {}
    for _, need in ipairs((q.data() and q.data().turnin) or {}) do
        local name = engine.inventory.nameOf(need.item)
        if not name then
            return false, "quest " .. QUEST .. " turn-in item "
                .. tostring(need.item) .. " has no name"
        end
        local qty = need.qty or 1
        if name == INSIGNIA then
            steps[#steps + 1] = { run = function()
                return Shared.ensureBag(name, qty)
            end }
        else
            steps[#steps + 1] = { run = function()
                return Supplies.ensureMaterial(name, qty, "Escherion")
            end }
        end
    end

    local ok, err = Class.runQuest(QUEST, steps, {
        choice = spec.itemId,
        register_rewards = true,
    })
    if not ok then return false, err end
    if not bot.inventory.owns(spec.itemId) then
        return false, choiceName .. " did not arrive after turn-in"
    end
    print(LABEL .. ": acquired " .. choiceName)
    return true
end

function M.getEmpoweredPrismaticManslayer(opts)
    opts = opts or {}
    local choice = opts.weapon
        or opts.choice
        or input("Weapon", "Empowered Prismatic Manslayers")
    return acquire(choice)
end

M.acquire = M.getEmpoweredPrismaticManslayer

function M.main()
    local ok, err = M.getEmpoweredPrismaticManslayer()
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
