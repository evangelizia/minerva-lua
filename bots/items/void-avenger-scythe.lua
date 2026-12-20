--- name: Void Avenger Scythe
--- keywords: void avenger scythe, scythe, sisyphean, batwing, eternal rest, 5025, ungodly reavers

-- Void Avenger Scythe, ported from
-- Other/Weapons/VoidAvengerScythe.cs (SkewsQuests): the Vath
-- saga chapters covering Snowbeard (319-322) and Donna Charmer
-- (324-327) run first, Evil reputation to rank 10, then quest
-- 5025 (Eternal Rest) whose turn-in pays the scythe Prime
-- Fiend's Demand (9558) consumes. Components: Batwing Scythe
-- (quest 498 loop off Blightfang after advancing slot for
-- 498), Death Scythe of Nulgath (Empowering Items 558, with
-- Secret Item 623 inside), Ungodly Reavers of Nulgath
-- (Juggernaut Items 837 choice), 200 Dark Crystal Shard,
-- 1000 Nulgath's Approval, 150 Void Aura, and five permanent
-- boss drops. Class swaps are not ported, matching the other
-- ports.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "VoidAvengerScythe"
local SCYTHE = "Void Avenger Scythe"
local BATWING = "Batwing Scythe"
local SECRET_ID = 4867

local Shared = require("lib.shared")
local Class = require("lib.class")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Evil = require("bots.rep.evil")
local VoidAura = require("bots.farm.void-aura")
local Vath = require("bots.story.chaos-lords.02-vath")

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

local function ensureBatwing()
    if bot.inventory.owns(BATWING) then return true end
    Shared.updateChain(498)
    bot.drop.add(BATWING)
    while not bot.inventory.owns(BATWING) do
        local q, err = Shared.acceptQuest(498)
        if not q then
            return false, "quest 498 did not accept: " .. tostring(err)
        end
        local ok, huntErr = Shared.huntMonster("darkoviagrave",
            "Blightfang", "Blightfang's Skull", 1,
            { timeout = false, quest = q })
        if not ok then return false, huntErr end
        local turned, turnErr = Shared.turnIn(q, {})
        if not turned then
            return false, "quest 498 turn-in failed: " .. tostring(turnErr)
        end
        if not bot.inventory.owns(BATWING) then
            Shared.waitFor(BATWING, 1, { timeout = 10000 })
        end
    end
    return true
end

local function ensureSecretItem()
    if bot.inventory.count(SECRET_ID) >= 1 then return true end
    bot.drop.add(SECRET_ID)
    local ok, err = Class.runQuest(623, {
        { run = function() return Uni13.farmUni13(1) end },
        { map = "willowcreek", monster = "Hidden Spy",
            item = "The Secret 1", qty = 1 },
    })
    if not ok then return false, err end
    if not Shared.waitFor(SECRET_ID, 1, { timeout = 10000 }) then
        return false, "Secret Item did not arrive after quest 623"
    end
    return true
end

local function ensureDeathScythe()
    if bot.inventory.owns("Death Scythe of Nulgath") then return true end
    bot.drop.add("Death Scythe of Nulgath")
    local ok, err = Class.runQuest(558, {
        { run = function() return Uni13.farmUni13(1) end },
        { run = function()
            return Supplies.ensureMaterial("Diamond of Nulgath", 10, "Escherion")
        end },
        { run = ensureSecretItem },
        { run = function()
            return Shared.ensureBag(SECRET_ID, 1)
        end },
        { map = "underworld", monster = "Undead Bruiser",
            item = "Undead Bruiser Sigil", qty = 1 },
    })
    if not ok then return false, err end
    if not Shared.waitFor("Death Scythe of Nulgath", 1,
        { timeout = 10000 }) then
        return false, "Death Scythe of Nulgath did not arrive after quest 558"
    end
    return true
end

local function ensureUngodlyReavers()
    local item = "Ungodly Reavers of Nulgath"
    if bot.inventory.owns(item) then return true end
    bot.drop.add(item)
    local preps = {
        function()
            return Supplies.ensureMaterial("Diamond of Nulgath", 13, "Escherion")
        end,
        function()
            return Supplies.ensureMaterial("Dark Crystal Shard", 50, "Escherion")
        end,
        function()
            return Supplies.ensureMaterial("Tainted Gem", 50, "Escherion")
        end,
        function()
            return Supplies.ensureMaterial("Voucher of Nulgath (non-mem)", 1, "Escherion")
        end,
        function()
            return Supplies.ensureMaterial("Gem of Nulgath", 20, "Escherion")
        end,
        function() return Totem.farm(3, {}) end,
    }
    for _, prep in ipairs(preps) do
        local ok, err = prep()
        if not ok then return false, err end
    end
    local ok, err = Class.runQuest(837, {
        { map = "underworld", monster = "Undead Bruiser",
            item = "Undead Bruiser Rune", qty = 1 },
    }, { choice = item })
    if not ok then return false, err end
    if not bot.inventory.owns(item)
        and not Shared.waitFor(item, 1, { timeout = 10000 }) then
        return false, item .. " did not arrive after quest 837"
    end
    return true
end

local function ensureApproval()
    if bot.inventory.count("Nulgath's Approval") >= 1000 then
        return true
    end
    bot.drop.add({ "Nulgath's Approval", "Archfiend's Favor" })
    local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left", nil,
        "Nulgath's Approval", 1000, { timeout = false })
    if not ok then return false, err end
    return true
end

local function acquire()
    local ok, err = sagaMain(Vath, "Vath saga (Snowbeard/Donna)")
    if not ok then return false, err end

    if bot.inventory.owns(SCYTHE) then
        print(LABEL .. ": already owned")
        return true
    end
    bot.drop.add(SCYTHE)

    if not Evil.main(10) then
        return false, "Evil reputation did not reach rank 10"
    end

    ok, err = Class.runQuest(5025, {
        { run = ensureBatwing },
        { run = function()
            return Supplies.ensureMaterial("Dark Crystal Shard", 200, "Escherion")
        end },
        { run = ensureDeathScythe },
        { run = ensureUngodlyReavers },
        { map = "dragonplane", monster = "Wind Elemental",
            item = "Scythe of Sisyphean", qty = 1 },
        { map = "void", monster = "Void Dragon",
            item = "Heart of the Void", qty = 1 },
        { map = "sepulchure", monster = "Dark Sepulchure",
            item = "The Scythe of Eternal Rest", qty = 1 },
        { run = ensureApproval },
        { map = "dragonheart", monster = "Avatar of Desolich",
            item = "Dracolich Destroyer Scythe", qty = 1 },
        { run = function()
            local auraOk, auraErr = VoidAura.farm(150, {})
            if not auraOk then return false, auraErr end
            return true
        end },
        { map = "citadel", monster = "Burning Witch",
            item = "Letter from Asuka and Tendou", qty = 1 },
    })
    if not ok then return false, err end
    if not bot.inventory.owns(SCYTHE)
        and not Shared.waitFor(SCYTHE, 1, { timeout = 10000 }) then
        return false, SCYTHE .. " did not arrive after quest 5025"
    end
    print(LABEL .. ": acquired")
    return true
end

M.getVoidAvengerScythe = acquire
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
