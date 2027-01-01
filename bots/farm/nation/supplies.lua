--- name: Supplies to Spin the Wheel
--- keywords: supplies, swindle, swindle's return policy, swindle's bonus deal, bonus deal, the refreshing deal, refreshing deal, 4777, totem of nulgath, swindle bilk's to go hut, to go hut, nation, nulgath, escherion, ultra chaos alteon, hydra, relic of chaos, tainted core, bamboozle vs drudgen, versus, unidentified 13, uni 13
--- select[Supplies reward]: All, Tainted Gem, Dark Crystal Shard, Diamond of Nulgath, Voucher of Nulgath, Voucher of Nulgath (non-mem), Gem of Nulgath, Unidentified 10, Unidentified 21, Essence of Nulgath
--- select[Swindle's Return reward]: All, Tainted Gem, Dark Crystal Shard, Diamond of Nulgath, Gem of Nulgath, Blood Gem of the Archfiend, Receipt of Swindle
--- select[Swindle's Return during Supplies]: Yes, No
--- select[Swindle's Bonus Deal reward]: All, Unidentified 13, Tainted Gem, Dark Crystal Shard, Diamond of Nulgath, Gem of Nulgath, Blood Gem of the Archfiend, Receipt of Swindle
--- select[Swindle's Bonus Deal during Supplies]: Yes, No
--- select[The Refreshing Deal during Supplies]: Yes, No
--- select[The Refreshing Deal reward]: Totem of Nulgath, Gem of Nulgath
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90
--- select[Source]: Auto, Boss, Bamboozle vs Drudgen
--- select[Max Stack for Relic of Chaos]: No, Yes

-- Supplies to Spin the Wheel (2857), Swindle's Return Policy (7551) and
-- Swindle's Bonus Deal (9542): accepts the Swindle quests while enabled, turns
-- in the Supplies quest for Relic of Chaos, and turns in Return Policy
-- whenever its five Unidentified items and a Dark Makai Rune are in hand.
-- Bonus Deal turns in its own five Unidentified items while the Swindle
-- Bilk's To Go Hut pet is owned and in the bag; it stays off without the pet.
-- The Refreshing Deal (4777) can also run during Supplies for a selected
-- Totem or Gem of Nulgath reward, turning in whenever its Unidentified 3,
-- Unidentified 10 and Blood Gem of the Archfiend ingredients are in the bag.
-- With max stack on, it farms Relic of Chaos to its 13 stack before turning
-- the quest in. Relics come from the Source select: the Boss source hunts the
-- selected boss, Bamboozle vs Drudgen turns in quest 609 (one Tainted Core
-- from the Tainted Elemental in evilmarsh per Relic, Crag & Bamboozle pet
-- required), and Auto tries Versus when that pet is usable, then the boss.
-- Ported from CoreNation.Supplies and SuppliesToSpinTheWheelofChance.cs.
-- Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Relic = require("bots.farm.materials.relic-of-chaos")
local NWNO = require("bots.farm.nation.new-worlds-new-opportunities")

local SUPPLIES_QUEST = 2857
local RETURN_QUEST = 7551
local BONUS_QUEST = 9542
local BONE_DUST_QUEST = 568
local BONUS_PET = "Swindle Bilk's To Go Hut"
local DARK_MAKAI_RUNE = "Dark Makai Rune"
local DARK_MAKAI_MAP = "evilmarsh"
local DARK_MAKAI_CELL = "Field1"
local DARK_MAKAI_PAD = "Left"
local BONE_DUST = "Bone Dust"
local BONE_DUST_PER_GEM = 25

local SUPPLIES_TARGETS = {
    { name = "Tainted Gem", max = 1000 },
    { name = "Dark Crystal Shard", max = 1000 },
    { name = "Diamond of Nulgath", max = 1000 },
    { name = "Voucher of Nulgath", max = 1 },
    { name = "Voucher of Nulgath (non-mem)", max = 1 },
    { name = "Gem of Nulgath", max = 1000 },
    { name = "Unidentified 10", max = 1000 },
    { name = "Unidentified 21", max = 1 },
    { name = "Essence of Nulgath", max = 100 },
}

local RETURN_TARGETS = {
    { name = "Tainted Gem", max = 1000 },
    { name = "Dark Crystal Shard", max = 1000 },
    { name = "Diamond of Nulgath", max = 1000 },
    { name = "Gem of Nulgath", max = 1000 },
    { name = "Blood Gem of the Archfiend", max = 100 },
    { name = "Receipt of Swindle", max = 100 },
}

local RETURN_CHOICES = {
    "Tainted Gem",
    "Dark Crystal Shard",
    "Diamond of Nulgath",
    "Gem of Nulgath",
    "Blood Gem of the Archfiend",
}

local BONUS_TARGETS = {
    { name = "Unidentified 13", max = 13 },
    { name = "Tainted Gem", max = 1000 },
    { name = "Dark Crystal Shard", max = 1000 },
    { name = "Diamond of Nulgath", max = 1000 },
    { name = "Gem of Nulgath", max = 1000 },
    { name = "Blood Gem of the Archfiend", max = 100 },
    { name = "Receipt of Swindle", max = 100 },
}

local BONUS_CHOICES = {
    "Unidentified 13",
    "Tainted Gem",
    "Dark Crystal Shard",
    "Diamond of Nulgath",
    "Gem of Nulgath",
    "Blood Gem of the Archfiend",
}

local RETURN_UNIS = {
    "Unidentified 1",
    "Unidentified 6",
    "Unidentified 9",
    "Unidentified 16",
    "Unidentified 20",
}

local BONUS_UNIS = {
    "Unidentified 14",
    "Unidentified 15",
    "Unidentified 17",
    "Unidentified 18",
    "Unidentified 32",
}

local function nameKey(text)
    local collapsed = tostring(text or ""):gsub("%s+", " ")
    return collapsed:match("^%s*(.-)%s*$"):lower()
end

local TRACKED = {}
do
    local seen = {}
    local function add(name)
        local key = nameKey(name)
        if not seen[key] then
            seen[key] = true
            TRACKED[#TRACKED + 1] = name
        end
    end
    for _, target in ipairs(SUPPLIES_TARGETS) do add(target.name) end
    for _, target in ipairs(RETURN_TARGETS) do add(target.name) end
    for _, target in ipairs(BONUS_TARGETS) do add(target.name) end
    for _, name in ipairs(RETURN_UNIS) do add(name) end
    for _, name in ipairs(BONUS_UNIS) do add(name) end
end

local function bagCounts()
    return bot.inventory.counts(TRACKED)
end

local function countOf(counts, name)
    return counts[nameKey(name)] or 0
end

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function targetByName(targets, name)
    for _, target in ipairs(targets) do
        if target.name == name then return target end
    end
end

local function pickTargets(targets, choice)
    if choice == "All" then return targets end
    local target = targetByName(targets, choice)
    if not target then return nil end
    return { target }
end

local function maxed(targets, counts)
    for _, target in ipairs(targets) do
        if countOf(counts, target.name) < target.max then return false end
    end
    return true
end

local function progress(targets, counts)
    local parts = {}
    for _, target in ipairs(targets) do
        parts[#parts + 1] = target.name .. " "
            .. math.min(countOf(counts, target.name), target.max)
            .. "/" .. target.max
    end
    return table.concat(parts, ", ")
end

local function ensureQuest(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if q.isAccepted() then return q end
    local accepted, err = q.accept()
    if not accepted then
        return nil, "quest " .. id .. " did not accept: " .. tostring(err)
    end
    return q
end

-- 2857/7551 turn-ins intermittently get no answer from the
-- server (Yokai drops them; other servers answer), especially
-- straight off a boss hunt. Turn in from wherever the hunt
-- ended, alive, and retry silent attempts with pauses
-- between instead of stopping the farm on the first silence.
local function turnInWithRetry(q, opts)
    local lastErr
    for _ = 1, 4 do
        if not bot.revive() then
            return false, "player dead before turn-in"
        end
        local turned, err = Shared.turnIn(q, opts)
        if turned or q.status() == "completed" then return true end
        lastErr = err
        if not q.isAccepted() then break end
        bot.wait(3000)
    end
    return false, lastErr
end

local function relicSourceOf(opts)
    return opts and opts.source or "Boss"
end

local function validRelicSource(relicSource)
    return relicSource == "Boss" or relicSource == "Auto"
        or relicSource == "Bamboozle vs Drudgen"
end

-- Bonus Deal is only offered by Swindle Bilk's To Go Hut and needs the pet
-- in the bag to accept. A banked copy is drawn in; a housed copy cannot be.
local function ensureBonusPet()
    if bot.inventory.count(BONUS_PET) > 0 then return true end
    if not bot.inventory.owns(BONUS_PET) then
        return false, BONUS_PET .. " pet required"
    end
    local ok, err = Shared.ensureBag(BONUS_PET, 1)
    if ok then return true end
    if bot.inventory.count(BONUS_PET, "house") > 0 then
        return false, "move " .. BONUS_PET
            .. " from house storage to your bag"
    end
    return false, "could not bring " .. BONUS_PET
        .. " into the bag: " .. tostring(err)
end

local function farmSupplies(boss, maxStackRelic, opts)
    local q, err = ensureQuest(SUPPLIES_QUEST)
    if not q then return false, err end
    local relicTarget = maxStackRelic and Relic.STACK or 1
    local hunted, huntErr = Relic.farmRelics(boss, relicTarget,
        { source = relicSourceOf(opts) })
    if not hunted then
        return false, huntErr
    end
    -- Versus accepts quest 609 while farming, so re-ensure Supplies is
    -- the accepted quest before turning it in, like Reagent Farm does.
    local ensured, ensureErr = ensureQuest(SUPPLIES_QUEST)
    if not ensured then return false, ensureErr end
    q = ensured
    local times = maxStackRelic and q.maxTurnIns() or 1
    if times < 1 then
        return false, "quest " .. SUPPLIES_QUEST .. " has no Relic of Chaos to turn in"
    end
    -- register_rewards stays off: 2857's roll pool has 41 prizes, and
    -- registering them all picks up every drop (including unique items
    -- already in the bank, whose refused pickups spam chat). This
    -- script registers only the rewards it actually tracks.
    local turned, turnErr = turnInWithRetry(q, { times = times,
        wait_rewards = false, register_rewards = false })
    if not turned then
        return false, "quest " .. SUPPLIES_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    return true
end

-- The five Unis must be in the bag, not equipped or banked, to turn in.
local function unisReady(unis, counts)
    local bankCounts
    local equippedCounts = bot.inventory.counts(unis, "equipped")
    for _, name in ipairs(unis) do
        if countOf(equippedCounts, name) > 0 then
            local ok, err = bot.inventory.unequip(name)
            if not ok then
                return false, "could not unequip " .. name .. ": " .. tostring(err)
            end
            local spent = 0
            while bot.inventory.count(name, "equipped") > 0 and spent < 5000 do
                spent = spent + bot.wait(100)
            end
            if bot.inventory.count(name, "equipped") > 0 then
                return false, name .. " is still equipped"
            end
            counts = bagCounts()
        end
        if countOf(counts, name) < 1 then
            bot.inventory.ensureBank()
            if not bankCounts then
                bankCounts = bot.inventory.counts(unis, "bank")
            end
            if countOf(bankCounts, name) > 0 then
                local ok, err = Shared.ensureBag(name)
                if not ok then return false, err end
                counts = bagCounts()
                bankCounts = nil
            end
        end
        if countOf(counts, name) < 1 then return false end
    end
    return true
end

local function pickChoice(choices, selected, targets, counts)
    if selected ~= "All" and selected ~= "Receipt of Swindle" then
        return selected
    end
    for _, name in ipairs(choices) do
        local target = targetByName(targets, name)
        local full = target and target.max
        if not full then
            for _, candidates in ipairs({ RETURN_TARGETS, BONUS_TARGETS }) do
                local fallback = targetByName(candidates, name)
                if fallback then
                    full = fallback.max
                    break
                end
            end
        end
        full = full or 1000
        if countOf(counts, name) < full then return name end
    end
    return choices[1]
end

local function farmReturnPolicy(selected, targets)
    local q, err = ensureQuest(RETURN_QUEST)
    if not q then return false, err end
    local hunted, huntErr = Shared.huntInCell(
        DARK_MAKAI_MAP, DARK_MAKAI_CELL, DARK_MAKAI_PAD,
        "Dark Makai", DARK_MAKAI_RUNE, 1)
    if not hunted then
        return false, "Dark Makai Rune hunt failed: " .. tostring(huntErr)
    end
    local choice = pickChoice(RETURN_CHOICES, selected, targets, bagCounts())
    local turned, turnErr = turnInWithRetry(q, { choice = choice,
        wait_rewards = false, register_rewards = false })
    if not turned then
        return false, "quest " .. RETURN_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    print("Swindle's Return: " .. choice .. " | " .. progress(targets, bagCounts()))
    return true
end

local function farmBonusDeal(selected, targets)
    local petOk, petErr = ensureBonusPet()
    if not petOk then return false, petErr end
    local q, err = ensureQuest(BONUS_QUEST)
    if not q then return false, err end
    local choice = pickChoice(BONUS_CHOICES, selected, targets, bagCounts())
    local turned, turnErr = turnInWithRetry(q, { choice = choice,
        wait_rewards = false, register_rewards = false })
    if not turned then
        return false, "quest " .. BONUS_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    print("Swindle's Bonus Deal: " .. choice .. " | "
        .. progress(targets, bagCounts()))
    return true
end

-- Spins Supplies (2857) until the bag holds qty of item, which must be one
-- of the quest's rewards. The reward is random, so this loops turn-ins
-- until the item lands. boss is a Relic of Chaos boss name or table (see
-- bots.farm.materials.relic-of-chaos); opts.source selects where Relics
-- come from ("Boss" default, "Auto", or "Bamboozle vs Drudgen").
-- Exported for other Nation farms that need a single reward, like
-- Unidentified 34.
function M.spinFor(item, qty, boss, opts)
    qty = qty or 1
    local relicSource = relicSourceOf(opts)
    if not validRelicSource(relicSource) then
        return false, "unknown Relic of Chaos source: "
            .. tostring(relicSource)
    end
    if relicSource ~= "Bamboozle vs Drudgen" then
        local bossOk = type(boss) == "table" and boss or Relic.bosses[boss]
        if not bossOk then
            return false, "unknown Relic of Chaos boss: " .. tostring(boss)
        end
    end
    bot.drop.add(item)
    while bot.inventory.count(item) < qty do
        local q, err = ensureQuest(SUPPLIES_QUEST)
        if not q then return false, err end
        local hunted, huntErr = Relic.farmRelics(boss, 1,
            { source = relicSource })
        if not hunted then return false, huntErr end
        local ensured, ensureErr = ensureQuest(SUPPLIES_QUEST)
        if not ensured then return false, ensureErr end
        q = ensured
        local before = bot.inventory.count(item)
        local turned, turnErr = turnInWithRetry(q, { times = 1,
            wait_rewards = false, register_rewards = false })
        if not turned then
            return false, "quest " .. SUPPLIES_QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        local spent = 0
        while bot.inventory.count(item) == before and spent < 2000 do
            spent = spent + bot.wait(100)
        end
    end
    return true
end

-- Spins Swindle's Return Policy (7551) for a chosen reward until the bag
-- holds qty of it, spinning Supplies (2857) between turn-ins until the five
-- Unidentified items are in hand. When Swindle Bilk's To Go Hut is owned,
-- Swindle's Bonus Deal (9542) turns in its own five Unidentified items for
-- the same reward along the way. Exported for Nation farms that need a
-- Return reward in bulk, like Archfiend's Abyssal Star and Blood Star costs.
function M.spinReturnFor(item, qty, boss, opts)
    qty = qty or 1
    local valid = false
    for _, name in ipairs(RETURN_CHOICES) do
        if name == item then valid = true end
    end
    if not valid then
        return false, "not a Swindle's Return reward: " .. tostring(item)
    end
    local relicSource = relicSourceOf(opts)
    if not validRelicSource(relicSource) then
        return false, "unknown Relic of Chaos source: "
            .. tostring(relicSource)
    end
    boss = boss or "Escherion"
    if relicSource ~= "Bamboozle vs Drudgen" then
        local bossOk = type(boss) == "table" and boss or Relic.bosses[boss]
        if not bossOk then
            return false, "unknown Relic of Chaos boss: " .. tostring(boss)
        end
    end
    local bonusPet = ensureBonusPet()
    local drops = { item, "Receipt of Swindle" }
    for _, name in ipairs(RETURN_UNIS) do drops[#drops + 1] = name end
    if bonusPet then
        for _, name in ipairs(BONUS_UNIS) do drops[#drops + 1] = name end
    end
    bot.drop.add(drops)
    while bot.inventory.count(item) < qty do
        local counts = bagCounts()
        local ready, readyErr = unisReady(RETURN_UNIS, counts)
        if readyErr then return false, readyErr end
        local ok, err
        if ready then
            ok, err = farmReturnPolicy(item, { { name = item, max = qty } })
        elseif bonusPet then
            local bonusReady, bonusErr = unisReady(BONUS_UNIS, counts)
            if bonusErr then return false, bonusErr end
            if bonusReady then
                ok, err = farmBonusDeal(item, { { name = item, max = qty } })
                if not ok then
                    print("Supplies: Swindle's Bonus Deal could not run: "
                        .. tostring(err) .. " (continuing without it)")
                    bonusPet = false
                    ok = nil
                end
            end
        end
        if ok == nil then
            ok, err = farmSupplies(boss, false, opts)
        end
        if not ok then return false, err end
        bot.wait(250)
    end
    return true
end

-- Spins Swindle's Bonus Deal (9542) for a chosen reward until the bag holds
-- qty of it, spinning Supplies (2857) between turn-ins for the five
-- Unidentified items. The Swindle Bilk's To Go Hut pet is required.
function M.spinBonusDealFor(item, qty, boss, opts)
    qty = qty or 1
    local valid = false
    for _, name in ipairs(BONUS_CHOICES) do
        if name == item then valid = true end
    end
    if not valid then
        return false, "not a Swindle's Bonus Deal reward: " .. tostring(item)
    end
    local relicSource = relicSourceOf(opts)
    if not validRelicSource(relicSource) then
        return false, "unknown Relic of Chaos source: "
            .. tostring(relicSource)
    end
    boss = boss or "Escherion"
    if relicSource ~= "Bamboozle vs Drudgen" then
        local bossOk = type(boss) == "table" and boss or Relic.bosses[boss]
        if not bossOk then
            return false, "unknown Relic of Chaos boss: " .. tostring(boss)
        end
    end
    local petOk, petErr = ensureBonusPet()
    if not petOk then return false, petErr end
    local drops = { item, "Receipt of Swindle" }
    for _, name in ipairs(BONUS_UNIS) do drops[#drops + 1] = name end
    bot.drop.add(drops)
    while bot.inventory.count(item) < qty do
        local ready, readyErr = unisReady(BONUS_UNIS, bagCounts())
        if readyErr then return false, readyErr end
        local ok, err
        if ready then
            ok, err = farmBonusDeal(item, { { name = item, max = qty } })
        else
            ok, err = farmSupplies(boss, false, opts)
        end
        if not ok then return false, err end
        bot.wait(250)
    end
    return true
end

-- Bone Dust Reagent (568): 25 Bone Dust from battleunderb pays one
-- Tainted Gem per turn-in, repeatable. Deterministic compared with
-- the wheel's random roll, so Tainted Gem falls back to it before
-- spinning.
local function farmBoneDustGems(qty)
    bot.drop.add({ "Tainted Gem", BONE_DUST })
    while bot.inventory.count("Tainted Gem") < qty do
        Shared.ensureBag(BONE_DUST, BONE_DUST_PER_GEM)
        if bot.inventory.count(BONE_DUST) < BONE_DUST_PER_GEM then
            local hunted, huntErr = Shared.huntInCell("battleunderb",
                "Enter", "Spawn", nil, BONE_DUST, BONE_DUST_PER_GEM,
                { timeout = false })
            if not hunted then return false, huntErr end
        end
        local q, err = ensureQuest(BONE_DUST_QUEST)
        if not q then return false, err end
        local before = bot.inventory.count("Tainted Gem")
        local turned, turnErr = turnInWithRetry(q, {
            wait_rewards = false, register_rewards = false })
        if not turned then
            return false, "quest " .. BONE_DUST_QUEST
                .. " turn-in failed: " .. tostring(turnErr)
        end
        if not Shared.waitFor("Tainted Gem", before + 1,
            { timeout = 10000 }) then
            return false, "Tainted Gem did not arrive after quest "
                .. BONE_DUST_QUEST .. " turn-in"
        end
    end
    return true
end

-- Farms a Nation material to qty in the bag, in the order the Skua
-- Nation farms use: Swindle's Return Policy pays the chosen reward in
-- bulk (with Swindle's Bonus Deal along the way when its pet is owned),
-- then Bone Dust Reagent for Tainted Gem, then the New Worlds pet
-- quest when a pet is owned, then spinning Supplies. Unidentified 13
-- rides Bonus Deal first and falls back to the other pet quest and
-- the wheel. Blood Gem of the Archfiend is a Return reward but not a
-- Supplies reward, so it never falls back to that spin.
-- Exported for Nation farms that need a material in bulk, like
-- Archfiend's star costs, the Roentgenium prerequisites and the Void
-- Crystals.
-- opts.source selects where spin Relics come from ("Boss" default,
-- "Auto", or "Bamboozle vs Drudgen"; see Relic.farmRelics).
function M.ensureMaterial(item, qty, boss, opts)
    qty = math.floor(tonumber(qty) or 1)
    if qty < 1 then qty = 1 end
    boss = boss or "Escherion"
    if Shared.ensureBag(item, qty) then return true end

    local inReturn, inBonus, inSupplies, cap = false, false, false, nil
    for _, name in ipairs(RETURN_CHOICES) do
        if name == item then inReturn = true end
    end
    for _, name in ipairs(BONUS_CHOICES) do
        if name == item then inBonus = true end
    end
    for _, target in ipairs(SUPPLIES_TARGETS) do
        if target.name == item then
            inSupplies = true
            cap = target.max
        end
    end
    if not cap then
        for _, target in ipairs(RETURN_TARGETS) do
            if target.name == item then cap = target.max end
        end
    end
    if not cap then
        for _, target in ipairs(BONUS_TARGETS) do
            if target.name == item then cap = target.max end
        end
    end
    if not inReturn and not inBonus and not inSupplies then
        return false, tostring(item)
            .. " is not a Supplies or Swindle reward"
    end
    if item == "Unidentified 13" then inSupplies = true end
    if cap and qty > cap then qty = cap end
    if Shared.ensureBag(item, qty) then return true end

    print("Supplies: farming " .. qty .. " " .. item
        .. " (holding " .. bot.inventory.count(item) .. ")")
    local ok, err
    if inReturn then
        ok, err = M.spinReturnFor(item, qty, boss, opts)
        if ok then return true end
        print("Supplies: Swindle's Return could not farm " .. item
            .. ": " .. tostring(err))
    elseif inBonus and ensureBonusPet() then
        ok, err = M.spinBonusDealFor(item, qty, boss, opts)
        if ok then return true end
        print("Supplies: Swindle's Bonus Deal could not farm " .. item
            .. ": " .. tostring(err))
    end
    if item == "Tainted Gem" then
        ok, err = farmBoneDustGems(qty)
        if ok then return true end
        print("Supplies: Bone Dust Reagent could not farm " .. item
            .. ": " .. tostring(err))
    end
    if NWNO.petQuest() then
        ok, err = NWNO.farm(item, qty)
        if ok then return true end
        print("Supplies: New Worlds could not farm " .. item
            .. ": " .. tostring(err))
    end
    if inSupplies then
        ok, err = M.spinFor(item, qty, boss, opts)
        if ok then return true end
    end
    return false, "could not farm " .. qty .. " " .. item
        .. ": " .. tostring(err)
end

function M.main()
    local suppliesChoice = input("Supplies reward", "All")
    local returnChoice = input("Swindle's Return reward", "All")
    local returnDuring = input("Swindle's Return during Supplies", "Yes") ~= "No"
    local bonusChoice = input("Swindle's Bonus Deal reward", "All")
    local bonusDuring = input("Swindle's Bonus Deal during Supplies", "Yes") ~= "No"
    local refreshingDuring = input("The Refreshing Deal during Supplies", "Yes") ~= "No"
    local refreshingChoice = input("The Refreshing Deal reward", "Totem of Nulgath")
    local boss = input("Relic of Chaos boss", "Escherion")
    local relicSource = input("Source", "Auto")
    local maxStackRelic = input("Max Stack for Relic of Chaos", "No") == "Yes"

    local suppliesTargets = pickTargets(SUPPLIES_TARGETS, suppliesChoice)
    if not suppliesTargets then
        print("Supplies: unknown Supplies reward: " .. suppliesChoice)
        return false
    end
    local returnTargets = pickTargets(RETURN_TARGETS, returnChoice)
    if not returnTargets then
        print("Supplies: unknown Swindle's Return reward: " .. returnChoice)
        return false
    end
    local bonusTargets = pickTargets(BONUS_TARGETS, bonusChoice)
    if not bonusTargets then
        print("Supplies: unknown Swindle's Bonus Deal reward: " .. bonusChoice)
        return false
    end
    if not validRelicSource(relicSource) then
        print("Supplies: unknown Source: " .. relicSource)
        return false
    end
    if relicSource ~= "Bamboozle vs Drudgen" and not Relic.bosses[boss] then
        print("Supplies: unknown Relic of Chaos boss: " .. boss)
        return false
    end
    local bonusOff
    if bonusDuring then
        local petOk, petErr = ensureBonusPet()
        if not petOk then
            bonusDuring = false
            bonusOff = petErr
        end
    end
    local RefreshingDeal
    local refreshingSpec
    local refreshingOff
    if refreshingDuring then
        RefreshingDeal = require("bots.farm.nation.the-refreshing-deal")
        refreshingSpec = RefreshingDeal.reward(refreshingChoice)
        if not refreshingSpec then
            print("Supplies: unknown The Refreshing Deal reward: "
                .. refreshingChoice)
            return false
        end
        if not RefreshingDeal.usable() then
            refreshingDuring = false
            refreshingOff = "Crag & Bamboozle pet required"
        end
    end

    local drops = {}
    for _, target in ipairs(SUPPLIES_TARGETS) do
        drops[#drops + 1] = target.name
    end
    if returnDuring then
        for _, name in ipairs(RETURN_UNIS) do drops[#drops + 1] = name end
        for _, target in ipairs(RETURN_TARGETS) do
            drops[#drops + 1] = target.name
        end
    end
    if bonusDuring then
        for _, name in ipairs(BONUS_UNIS) do drops[#drops + 1] = name end
        for _, target in ipairs(BONUS_TARGETS) do
            drops[#drops + 1] = target.name
        end
    end
    if refreshingDuring then
        drops[#drops + 1] = "Unidentified 3"
        drops[#drops + 1] = "Unidentified 10"
        drops[#drops + 1] = "Blood Gem of the Archfiend"
        drops[#drops + 1] = refreshingSpec.item
    end
    bot.drop.add(drops)

    print("Supplies: Supplies reward " .. suppliesChoice
        .. ", Swindle's Return " .. (returnDuring and returnChoice or "off")
        .. ", Swindle's Bonus Deal " .. (bonusDuring and bonusChoice or "off")
        .. ", The Refreshing Deal "
        .. (refreshingDuring and refreshingChoice or "off")
        .. ", Relic from " .. relicSource
        .. (relicSource ~= "Bamboozle vs Drudgen" and " (" .. boss .. ")" or "")
        .. (maxStackRelic and " (max stack)" or ""))
    if bonusOff then
        print("Supplies: Swindle's Bonus Deal off: " .. bonusOff)
    end
    if refreshingOff then
        print("Supplies: The Refreshing Deal off: " .. refreshingOff)
    end

    local counts = bagCounts()
    local suppliesDone = maxed(suppliesTargets, counts)
    local returnDone = (not returnDuring) or maxed(returnTargets, counts)
    local bonusDone = (not bonusDuring) or maxed(bonusTargets, counts)
    local refreshingDone = (not refreshingDuring)
        or bot.inventory.count(refreshingSpec.item) >= refreshingSpec.max
    local cycles = 0

    while not (suppliesDone and returnDone and bonusDone and refreshingDone) do
        cycles = cycles + 1
        local wheelDone = suppliesDone and returnDone and bonusDone

        if not wheelDone then
            if returnDuring and not returnDone and not bot.quest(RETURN_QUEST).isAccepted() then
                local accepted, acceptErr = ensureQuest(RETURN_QUEST)
                if not accepted then
                    print("Supplies: " .. tostring(acceptErr))
                    return false
                end
                print("Supplies: Swindle's Return Policy accepted")
            end
            if bonusDuring and not bonusDone and not bot.quest(BONUS_QUEST).isAccepted() then
                local accepted, acceptErr = ensureQuest(BONUS_QUEST)
                if not accepted then
                    print("Supplies: " .. tostring(acceptErr))
                    return false
                end
                print("Supplies: Swindle's Bonus Deal accepted")
            end

            local ok, err = farmSupplies(boss, maxStackRelic,
                { source = relicSource })
            if not ok then
                print("Supplies: " .. tostring(err))
                return false
            end
            counts = bagCounts()
            local suppliesMaxed = maxed(suppliesTargets, counts)
            if not suppliesDone and suppliesMaxed then
                print("Supplies: selected Supplies reward maxed")
            end
            suppliesDone = suppliesMaxed

            if returnDuring and not returnDone then
                returnDone = maxed(returnTargets, counts)
                if not returnDone then
                    local ready, readyErr = unisReady(RETURN_UNIS, counts)
                    if readyErr then
                        print("Supplies: " .. tostring(readyErr))
                        return false
                    end
                    counts = bagCounts()
                    if ready then
                        local done, returnErr = farmReturnPolicy(returnChoice, returnTargets)
                        if not done then
                            print("Supplies: " .. tostring(returnErr))
                            return false
                        end
                        bot.wait(250)
                        counts = bagCounts()
                        returnDone = maxed(returnTargets, counts)
                        if returnDone then
                            print("Supplies: selected Swindle's Return reward maxed")
                        end
                    end
                end
            end

            if bonusDuring and not bonusDone then
                bonusDone = maxed(bonusTargets, counts)
                if not bonusDone then
                    local ready, readyErr = unisReady(BONUS_UNIS, counts)
                    if readyErr then
                        print("Supplies: " .. tostring(readyErr))
                        return false
                    end
                    counts = bagCounts()
                    if ready then
                        local done, bonusErr = farmBonusDeal(bonusChoice, bonusTargets)
                        if not done then
                            print("Supplies: " .. tostring(bonusErr))
                            return false
                        end
                        bot.wait(250)
                        counts = bagCounts()
                        bonusDone = maxed(bonusTargets, counts)
                        if bonusDone then
                            print("Supplies: selected Swindle's Bonus Deal reward maxed")
                        end
                    end
                end
            end
        end

        if refreshingDuring and not refreshingDone then
            local have = bot.inventory.count(refreshingSpec.item)
            if have >= refreshingSpec.max then
                refreshingDone = true
                print("Supplies: selected The Refreshing Deal reward maxed")
            elseif RefreshingDeal.ingredientsReady() then
                local prereqOk, prereqErr = RefreshingDeal.ensurePrereqs()
                if not prereqOk then
                    print("Supplies: The Refreshing Deal cannot run: "
                        .. tostring(prereqErr))
                    return false
                end
                local done, refreshErr = RefreshingDeal.tryTurnIn(refreshingChoice)
                if not done then
                    print("Supplies: The Refreshing Deal: "
                        .. tostring(refreshErr))
                    return false
                end
                bot.wait(250)
                if bot.inventory.count(refreshingSpec.item) >= refreshingSpec.max then
                    refreshingDone = true
                    print("Supplies: selected The Refreshing Deal reward maxed")
                end
            elseif wheelDone then
                local ready, readyErr = RefreshingDeal.ensureIngredients(boss)
                if not ready then
                    print("Supplies: The Refreshing Deal: "
                        .. tostring(readyErr))
                    return false
                end
            end
        end

        if cycles % 25 == 0 then
            counts = bagCounts()
            print("Supplies: " .. progress(suppliesTargets, counts)
                .. (returnDuring and (" | Swindle's Return: " .. progress(returnTargets, counts)) or "")
                .. (bonusDuring and (" | Swindle's Bonus Deal: " .. progress(bonusTargets, counts)) or "")
                .. (refreshingDuring and (" | The Refreshing Deal: " .. refreshingSpec.item
                    .. " " .. math.min(bot.inventory.count(refreshingSpec.item), refreshingSpec.max)
                    .. "/" .. refreshingSpec.max) or ""))
        end
        bot.wait(250)
    end

    print("Supplies: done")
    return true
end

if IS_MAIN then
    M.main()
end

return M
