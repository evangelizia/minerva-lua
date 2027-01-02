--- name: Prime Fiend Shard Storyline
--- keywords: prime fiend shard, fiend shard storyline, ravenous, 9555, 9556, 9557, 9558, 9559, gluttonous maw

-- Prime Fiend Shard storyline, ported from
-- Nation/Various/PrimeFiendShard.cs (Storyline): Void Highlord
-- first, 10 Roentgenium of Nulgath checked, the Prime Fiend
-- Shard bought with one Essence of Nulgath after the Void Chasm
-- storyline (9543-9552) the shop sits behind, then quests
-- 9555-9559 (slot 544) fed, grown, evolved, demanded and
-- finales. Every turn-in is an item farmed or merged from the
-- prerequisite modules; the finale burns 13 Unidentified 13,
-- 750 Tainted Gem, 400 Dark Crystal Shard, 1000 Diamond,
-- 60 Totem, 300 Gem, 100 Blood Gem and 10 Roentgenium. The
-- Roentgenium/Elders' Blood daily gate can stop the finale
-- short -- rerunning resumes at 9559. The finale materials and
-- the Roent turn-in stockpile are prefarmed before the gate, so
-- the multi-day Elders' Blood wait banks progress instead of
-- dying at 0/10 with everything still unfarmed. Ravenous (9560)
-- turns in the Gluttonous Maw in the forge unlock script after
-- this.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "PrimeFiendShard"

local Shared = require("lib.shared")
local Class = require("lib.class")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Gem = require("bots.farm.nation.gem-of-nulgath")
local Roentgenium = require("bots.farm.nation.roentgenium-of-nulgath")
local VoidHighlord = require("bots.class.void-highlord")
local VoidPaladin = require("bots.class.void-paladin")
local TempleDelveMerge = require("bots.farm.merges.temple-delve")
local DirtlickersMerge = require("bots.farm.merges.dirtlickers")
local NulgathDiamondMerge = require("bots.farm.merges.nulgath-diamond")
local VoidRefugeMerge = require("bots.farm.merges.void-refuge")
local DilligasMerge = require("bots.farm.merges.dilligas")
local VoidSpartan = require("bots.items.void-spartan")
local SwirlingAbyss = require("bots.items.boosted.swirling-the-abyss")
local EnchantedOrbs = require("bots.items.archfiend-enchanted-orbs")
local VoidAvenger = require("bots.items.boosted.void-avenger-scythe")
local DeathLord = require("bots.items.boosted.archfiend-deathlord")
local Wrath = require("bots.items.wrath-of-nulgath")
local NDW = require("bots.farm.nation.nulgath-demands-work")
local VoidChasm = require("bots.story.nation.void-chasm")

local BOSS = "Escherion"
local SHARD = "Prime Fiend Shard"

local function chainDone(questId)
    return Shared.chainCompleted(bot.quest(questId))
end

local function runQuest(questId, steps)
    local ok, err = Class.runQuest(questId, steps)
    if not ok then return false, err end
    return true
end

local function matStep(item, quant)
    return function()
        return Supplies.ensureMaterial(item, quant, BOSS)
    end
end

local function bagStep(item, qty)
    return function()
        local ok, err = Shared.ensureBag(item, qty or 1)
        if not ok then return false, err end
        return true
    end
end

-- The finale's turn-in materials, shared by the prefarm phase and
-- quest 9559. Each step checks the bag first, so rerunning them
-- tops up what a turn-in spent instead of refarming everything.
local FINALE_MATERIAL_STEPS = {
    { run = function() return Uni13.farmUni13(13) end },
    { run = matStep("Tainted Gem", 750) },
    { run = matStep("Dark Crystal Shard", 400) },
    { run = matStep("Diamond of Nulgath", 1000) },
    { run = function()
        local got, gotErr = Totem.farm(60, {})
        if not got then
            return false, "Totem of Nulgath: " .. tostring(gotErr)
        end
        return true
    end },
    { run = function()
        local got, gotErr = Gem.farm(300, {})
        if not got then
            return false, "Gem of Nulgath: " .. tostring(gotErr)
        end
        return true
    end },
    { run = matStep("Blood Gem of the Archfiend", 100) },
}

local function unequipStep(names)
    return function()
        for _, name in ipairs(names) do
            if bot.inventory.count(name, "equipped") > 0 then
                local ok, err = bot.inventory.unequip(name)
                if not ok then
                    return false, "could not unequip " .. name
                        .. ": " .. tostring(err)
                end
                local spent = 0
                while bot.inventory.count(name, "equipped") > 0
                    and spent < 5000 do
                    spent = spent + bot.wait(100)
                end
                if bot.inventory.count(name, "equipped") > 0 then
                    return false, name .. " is still equipped"
                end
            end
        end
        return true
    end
end

local function mergeBuyStep(module, item)
    return function()
        if bot.inventory.count(item) >= 1 then return true end
        local ok = module.buy(item, 1)
        if not ok then
            return false, item .. " merge buy failed"
        end
        return Shared.ensureBag(item, 1)
    end
end

local function ensureDragonboneAxe()
    local axe = "Dual Dragonbone Axe of Nulgath"
    if Shared.ensureBag(axe, 1) then return true end
    bot.drop.add(axe)
    local ok, err = runQuest(629, {
        { run = function()
            return Supplies.spinFor("Unidentified 21", 1, BOSS)
        end },
        { run = matStep("Diamond of Nulgath", 7) },
        { run = matStep("Dark Crystal Shard", 13) },
        { run = matStep("Tainted Gem", 13) },
        { run = function() return Uni13.farmUni13(1) end },
        { map = "evilmarsh", monster = "Tainted Elemental",
            item = "Tainted Rune of Evil", qty = 1 },
    })
    if not ok then return false, err end
    if not Shared.waitFor(axe, 1, { timeout = 10000 }) then
        return false, axe .. " did not arrive after quest 629"
    end
    return Shared.ensureBag(axe, 1)
end

local function ensureShard()
    -- Shop 2410 sits behind the Void Chasm storyline (9543-9552);
    -- Skua runs it before the buy (VoidChasmMerge.BuyAllMerge).
    if not VoidChasm.main() then
        return false, "Void Chasm storyline did not complete"
    end
    -- The shard is a house-kind item: a stack that round-trips through
    -- the bank lands in the house list, never the bag, so bag counts
    -- alone miss a shard the account already has (and the shop refuses
    -- to sell a second). Ownership anywhere is enough for the quests
    -- ahead; draw it toward the bag best-effort and move on.
    if bot.inventory.owns(SHARD) then
        Shared.ensureBag(SHARD, 1)
        return true
    end
    -- The buy packet can be answered while the grant lands outside the
    -- bag (a bank stack, the floor, the house list), which the arrival
    -- wait in buyAndWait cannot see; pick it up wherever it landed and
    -- retry the buy once before giving up. A refused buy consumes no
    -- Essence, and a landed one is caught by the owns check, so the
    -- retry never double-spends.
    local lastErr
    for attempt = 1, 2 do
        local ok, err = Supplies.ensureMaterial("Essence of Nulgath", 1, BOSS)
        if not ok then return false, err end
        local bought, buyErr = Shared.buyAndWait(2410, "voidchasm", SHARD)
        if bought then
            Shared.ensureBag(SHARD, 1)
            return true
        end
        lastErr = buyErr
        bot.drop.pickup({ SHARD })
        if bot.inventory.owns(SHARD) then
            Shared.ensureBag(SHARD, 1)
            return true
        end
        print(LABEL .. ": " .. SHARD .. " buy attempt " .. attempt
            .. " did not land (bag " .. bot.inventory.count(SHARD)
            .. ", bank " .. bot.inventory.count(SHARD, "bank")
            .. ", house " .. bot.inventory.count(SHARD, "house")
            .. "; " .. tostring(lastErr) .. ")")
    end
    return false, SHARD .. " buy failed: " .. tostring(lastErr)
end

local function ensureRoentgeniums(quant)
    if bot.inventory.count("Roentgenium of Nulgath") >= quant then
        return true
    end
    local ok, err, capped = Roentgenium.farm(quant, { boss = BOSS })
    if not ok and not capped then return false, err end
    if bot.inventory.count("Roentgenium of Nulgath") < quant then
        return false, "not enough Roentgeniums ("
            .. bot.inventory.count("Roentgenium of Nulgath") .. "/" .. quant
            .. "): the Elders' Blood daily gate stops the farm -- "
            .. "rerun tomorrow"
    end
    return true
end

-- Prefarm phase: the finale materials, the Roentgenium turn-in
-- stockpile, and the ten Roents themselves, all before the shard
-- and the quest chain. The Elders' Blood daily pays one Roent a
-- day, so on a fresh day this stops at the gate with everything
-- else banked; rerunning resumes from the bag and the stockpile.
local function prefarm()
    print(LABEL .. ": prefarming the finale materials and Roent turn-ins")
    for _, step in ipairs(FINALE_MATERIAL_STEPS) do
        local ok, err = step.run()
        if not ok then return false, err end
    end
    local stocked, stockErr = Roentgenium.prefarmMaterials(10, { boss = BOSS })
    if not stocked then return false, stockErr end
    return ensureRoentgeniums(10)
end

local function run()
    if chainDone(9559) then
        print(LABEL .. ": already complete")
        return true
    end
    print(LABEL .. ": if you plan to spend insignias on"
        .. " Roentgeniums, do it before starting -- the finale"
        .. " stops without 10 held")

    local ok, err = VoidHighlord.getVoidHighlord()
    if not ok then return false, "Void Highlord: " .. tostring(err) end

    ok, err = prefarm()
    if not ok then return false, err end

    ok, err = ensureShard()
    if not ok then return false, err end

    ok, err = runQuest(9555, {
        { run = ensureDragonboneAxe },
        { run = function() return Uni13.farmUni13(13) end },
        { run = matStep("Essence of Nulgath", 20) },
        { run = mergeBuyStep(TempleDelveMerge, "Void Nation Caster") },
        { run = mergeBuyStep(DirtlickersMerge, "Iron Dreadsaw") },
        { run = function()
            if bot.inventory.count("Nation Soulstealer") >= 1 then return true end
            -- Skua's BuyItem shopItemID for this row (3615), not the
            -- item's id: the shop carries two Soulstealer recipes.
            local bought, buyErr = Shared.buyAndWait(1206, "shadowblast",
                "Nation Soulstealer", 1, { shopItemId = 3615 })
            if not bought then
                return false, "Nation Soulstealer buy failed: "
                    .. tostring(buyErr)
            end
            return true
        end },
        { run = bagStep("Dual Dragonbone Axe of Nulgath") },
        { run = bagStep("Nation Soulstealer") },
    })
    if not ok then return false, err end

    ok, err = runQuest(9556, {
        { run = matStep("Essence of Nulgath", 40) },
        { run = mergeBuyStep(NulgathDiamondMerge, "Abyssal Priest of Nulgath") },
        { run = mergeBuyStep(NulgathDiamondMerge, "Storm Knight") },
        { run = function()
            local got, gotErr = VoidPaladin.getVoidPaladin()
            if not got then return false, gotErr end
            return Shared.ensureBag("Void Paladin", 1)
        end },
        { run = function()
            local got, gotErr = VoidSpartan.getVoidSpartan()
            if not got then return false, gotErr end
            return Shared.ensureBag("Void Spartan", 1)
        end },
        { run = unequipStep({ "Void Paladin", "Void Spartan" }) },
    })
    if not ok then return false, err end

    ok, err = runQuest(9557, {
        { run = function()
            local got, gotErr = SwirlingAbyss.getVoidSoulOfNulgath()
            if not got then return false, gotErr end
            return true
        end },
        { run = function()
            local got, gotErr = EnchantedOrbs.getArchfiendEnchantedOrbs(BOSS)
            if not got then return false, gotErr end
            return Shared.ensureBag("ArchFiend Enchanted Orbs", 1)
        end },
        { run = mergeBuyStep(NulgathDiamondMerge, "Blood Ranger") },
        { run = mergeBuyStep(VoidRefugeMerge, "Envenomed Edge of Nulgath") },
        { run = matStep("Essence of Nulgath", 60) },
        { run = unequipStep({ "Envenomed Edge of Nulgath", "Blood Ranger" }) },
    })
    if not ok then return false, err end

    ok, err = runQuest(9558, {
        { run = function()
            local got, gotErr = VoidAvenger.getVoidAvengerScythe()
            if not got then return false, gotErr end
            return Shared.ensureBag("Void Avenger Scythe", 1)
        end },
        { run = function()
            local got, gotErr = NDW.quest("Doomblade of Destruction", 1, BOSS)
            if not got then return false, gotErr end
            return Shared.ensureBag("Doomblade of Destruction", 1)
        end },
        { run = function()
            local got, gotErr = DeathLord.getArchfiendDeathLord(BOSS)
            if not got then return false, gotErr end
            return Shared.ensureBag("Archfiend DeathLord", 1)
        end },
        { run = function()
            local got, gotErr = Wrath.getWrathOfNulgath(BOSS)
            if not got then return false, gotErr end
            return Shared.ensureBag("Wrath of Nulgath", 1)
        end },
        { run = mergeBuyStep(DilligasMerge, "Ancient Shogun Armor") },
        { run = unequipStep({
            "Void Avenger Scythe", "Doomblade of Destruction",
            "Archfiend DeathLord", "Wrath of Nulgath",
            "Ancient Shogun Armor",
        }) },
    })
    if not ok then return false, err end

    local finaleSteps = {}
    for _, step in ipairs(FINALE_MATERIAL_STEPS) do
        finaleSteps[#finaleSteps + 1] = step
    end
    finaleSteps[#finaleSteps + 1] =
        { run = function() return ensureRoentgeniums(10) end }
    finaleSteps[#finaleSteps + 1] = bagStep("Unidentified 13", 13)
    finaleSteps[#finaleSteps + 1] = bagStep("Roentgenium of Nulgath", 10)

    ok, err = runQuest(9559, finaleSteps)
    if not ok then return false, err end

    print(LABEL .. ": complete")
    return true
end

function M.storyline()
    local ok, err = run()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
    end
    return ok
end

M.main = M.storyline

if IS_MAIN then
    M.main()
end

return M
