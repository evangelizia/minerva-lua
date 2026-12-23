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
-- comes from A Test of Temptation (8496, members-only, Good
-- rank 10, accept item Taro's Manslayer off Taro Blademaster):
-- held bases are used as-is (the other variant substitutes
-- when owned), members farm the quest, and free accounts stop
-- with that reason. The 25 Insignias must already be held, as
-- in Skua. Level 95 is required, farmed first when short.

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
local GoodRep = require("bots.rep.good")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")

local WEAPONS = {
    ["Empowered Prismatic Manslayer"] = {
        name = "Empowered Prismatic Manslayer",
        itemId = 70445, base = "Taro's Prismatic Manslayer", baseId = 47205,
    },
    ["Empowered Prismatic Manslayers"] = {
        name = "Empowered Prismatic Manslayers",
        itemId = 70446, base = "Taro's Dual Prismatic Manslayers", baseId = 47206,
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

-- Supplies steps for a quest whose turn-ins are Nation
-- materials (plus the pre-held Insignia row when present).
local function suppliesSteps(questId)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then return nil, why end
    local steps = {}
    for _, need in ipairs((q.data() and q.data().turnin) or {}) do
        local name = engine.inventory.nameOf(need.item)
        if not name then
            return nil, "quest " .. questId .. " turn-in item "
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
    return steps
end

-- The base weapon for `spec`: held (chosen variant), held (the
-- other variant, substituted), or farmed through A Test of
-- Temptation (8496) for members. Answers the spec to use.
local BASE_QUEST = 8496
local function ensureBase(spec, choiceName)
    if Shared.ensureBag(spec.base, 1) then return spec end
    for name, other in pairs(WEAPONS) do
        if name ~= choiceName and Shared.ensureBag(other.base, 1) then
            print(LABEL .. ": " .. spec.base .. " not held; using "
                .. other.base .. " instead")
            return other
        end
    end
    if not engine.player.upgraded then
        return nil, "missing base weapon " .. spec.base
            .. " (reward of A Test of Temptation, members only); "
            .. "upgrade this account or use one that already has it"
    end
    print(LABEL .. ": farming base weapon " .. spec.base
        .. " through quest " .. BASE_QUEST)
    if not Tercessuinotlim.ensureUnlocked() then
        return nil, "Tercessuinotlim not unlocked (needed for Taro's Manslayer)"
    end
    if not Shared.ensureBag("Taro's Manslayer", 1) then
        bot.drop.add("Taro's Manslayer")
        local ok, err = Shared.huntMonster("tercessuinotlim",
            "Taro Blademaster", "Taro's Manslayer", 1, { timeout = false })
        if not ok then return nil, err end
        if not Shared.ensureBag("Taro's Manslayer", 1) then
            return nil, "Taro's Manslayer did not arrive"
        end
    end
    if (bot.faction("Good").rank or 0) < 10 then
        if not GoodRep.main(10) then
            return nil, "Good rank 10 required for quest " .. BASE_QUEST
        end
    end
    local steps, stepsErr = suppliesSteps(BASE_QUEST)
    if not steps then return nil, stepsErr end
    local ok, err = Class.runQuest(BASE_QUEST, steps, {
        choice = spec.baseId,
        register_rewards = true,
    })
    if not ok then return nil, err end
    local bagged, bagErr = Shared.ensureBag(spec.base, 1)
    if not bagged then return nil, bagErr end
    return spec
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
    local ensured, ensureErr = ensureBase(spec, choiceName)
    if not ensured then return false, ensureErr end
    spec = ensured
    choiceName = spec.name
    if total(INSIGNIA) < INSIGNIA_QTY then
        return false, "need " .. INSIGNIA_QTY .. " " .. INSIGNIA
            .. ", holding " .. total(INSIGNIA) .. " (bring them first)"
    end
    bot.drop.add(choiceName)
    if not Leveling.farm(LEVEL) then
        return false, "level " .. LEVEL .. " required for quest " .. QUEST
    end

    local steps, stepsErr = suppliesSteps(QUEST)
    if not steps then return false, stepsErr end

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
