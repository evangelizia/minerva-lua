--- name: Reagent Farm
--- keywords: reagent farm, reagents, nation, nulgath, versus, bamboozle vs drudgen, wheel, supplies to spin the wheel, drudgen, assisting drudgen, return, swindle's return policy, tainted gem, dark crystal shard, diamond of nulgath, gem of nulgath, blood gem of the archfiend, essence of nulgath, relic of chaos, tainted core
--- select[Reagent]: All, Tainted Gem, Dark Crystal Shard, Diamond of Nulgath, Gem of Nulgath, Blood Gem of the Archfiend, Essence of Nulgath
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90
--- select[Assisting Drudgen]: Yes, No

-- Reagent Farm: farms the Nation reagents to their stack caps in one loop,
-- the way the Grimoire bot of the same name does. Each cycle stacks Relic
-- of Chaos through Bamboozle vs Drudgen (609, Tainted Core from the Tainted
-- Elemental in evilmarsh, Crag & Bamboozle pet required) when the pet is
-- usable and falls back to a Relic boss otherwise, spins Supplies to Spin
-- The Wheel of Chance (2857) for the stacked Relics, and turns in
-- Swindle's Return Policy (7551) through supplies whenever the five
-- Unidentified items are held, choosing the first reagent under its cap.
-- Once per run, when the account can take it, one Assisting Drudgen (5816)
-- turn-in spends the daily Seal of Light (3826) on the first reagent under
-- its cap that the quest pays. Wheel and Return drops are picked up along
-- the way, so the Unidentified items the Return policy spends build up from
-- the spins themselves.
-- Each cycle also farms one set of Bone Dust in battleunderb and turns
-- in Bone Dust Reagent (568, 25 dust per Tainted Gem) while Tainted Gem
-- is under its cap, plus any extra sets already held.
--
-- M.farm(opts) farms to the caps in the bag. opts.reagent is "All" (the
-- default) or one reagent name, opts.boss is a Relic of Chaos boss name
-- for the fallback Relic source, and opts.drudgen (default true) gates the
-- Assisting Drudgen pass. Fights with the equipped class, like the other
-- Nation farms.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Relic = require("bots.farm.materials.relic-of-chaos")

local WHEEL_QUEST = 2857
local DRUDGEN_QUEST = 5816
local BONE_DUST_QUEST = 568
local SEAL_QUEST = 3826
local SEAL_CHAIN_QUEST = 3824
local FIEND_SEAL_QUEST = 4748

local RELIC = "Relic of Chaos"
local DRUDGEN_PET = "Drudgen the Assistant"
local TENDURRR = "Tendurrr The Assistant"
local TWIN_BLADE = "Twin Blade of Nulgath"
local SEAL_OF_LIGHT = "Seal of Light"
local SECRET = "The Secret 1"
local ESSENCE = "Essence of Nulgath"
local APPROVAL = "Nulgath's Approval"
local FAVOR = "Archfiend's Favor"
local CUBES = "Cubes"
local FIEND_SEAL = "Fiend Seal"
local BONE_DUST = "Bone Dust"
local BONE_DUST_PER_GEM = 25

local TARGETS = {
    { name = "Tainted Gem", max = 1000 },
    { name = "Dark Crystal Shard", max = 1000 },
    { name = "Diamond of Nulgath", max = 1000 },
    { name = "Gem of Nulgath", max = 1000 },
    { name = "Blood Gem of the Archfiend", max = 100 },
    { name = "Essence of Nulgath", max = 100 },
}

-- Swindle's Return Policy choices, in pick order. Essence of Nulgath is a
-- Wheel reward only, so it is never picked here.
local RETURN_CHOICES = {
    "Tainted Gem",
    "Dark Crystal Shard",
    "Diamond of Nulgath",
    "Gem of Nulgath",
    "Blood Gem of the Archfiend",
}

-- Assisting Drudgen choices: reagent name to amount paid per turn-in.
local DRUDGEN_GAINS = {
    ["Tainted Gem"] = 20,
    ["Dark Crystal Shard"] = 10,
    ["Diamond of Nulgath"] = 20,
    ["Gem of Nulgath"] = 10,
    ["Blood Gem of the Archfiend"] = 4,
}

local UNIS = {
    "Unidentified 1",
    "Unidentified 6",
    "Unidentified 9",
    "Unidentified 16",
    "Unidentified 20",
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
    for _, target in ipairs(TARGETS) do add(target.name) end
    for _, name in ipairs(UNIS) do add(name) end
    add("Receipt of Swindle")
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

local function targetsFor(choice)
    if choice == "All" then return TARGETS end
    for _, target in ipairs(TARGETS) do
        if target.name == choice then return { target } end
    end
    return nil
end

local function targetMax(targets, name)
    for _, target in ipairs(targets) do
        if target.name == name then return target.max end
    end
    return nil
end

local function allMaxed(targets, counts)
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

local function snapshot(targets, counts)
    local parts = {}
    for _, target in ipairs(targets) do
        parts[#parts + 1] = countOf(counts, target.name)
    end
    for _, name in ipairs(UNIS) do
        parts[#parts + 1] = countOf(counts, name)
    end
    parts[#parts + 1] = countOf(counts, "Receipt of Swindle")
    return table.concat(parts, ",")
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
        return nil, "quest " .. id .. " did not accept: "
            .. tostring(err)
    end
    return q
end

-- Stacks Relics for the Wheel: Versus turn-ins while the Crag pet works,
-- then the selected boss for whatever is still missing.
local function getRelics(boss, state)
    if not state.versusBlocked and Relic.cragPetUsable() then
        local ok, err = Relic.farmVersus(Relic.STACK)
        if not ok then
            state.versusBlocked = true
            print("Reagent Farm: Versus unavailable ("
                .. tostring(err) .. "), falling back to " .. boss)
        end
        if bot.inventory.count(RELIC) > 0 then return true end
    end
    local q, err = ensureQuest(WHEEL_QUEST)
    if not q then return false, err end
    local hunted, huntErr = Relic.hunt(boss, 1)
    if not hunted then return false, huntErr end
    return bot.inventory.count(RELIC) > 0
end

local function spinWheel()
    local q, err = ensureQuest(WHEEL_QUEST)
    if not q then return false, err end
    local times = q.maxTurnIns()
    if times < 1 then
        return false, "quest " .. WHEEL_QUEST
            .. " has no Relic of Chaos to turn in"
    end
    local turned, turnErr = Shared.turnIn(q, {
        times = times, wait_rewards = false,
    })
    if not turned then
        return false, "quest " .. WHEEL_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    bot.wait(250)
    return true
end

-- The five Return Unidentified items must be in the bag to turn 7551 in:
-- unequip a worn copy, draw a banked one. Mirrors supplies' own check, so
-- the Return pass only runs when the spins already paid for it.
local function unisReady()
    local counts = bagCounts()
    local bankCounts
    local equippedCounts = bot.inventory.counts(UNIS, "equipped")
    for _, name in ipairs(UNIS) do
        if countOf(equippedCounts, name) > 0 then
            local ok, err = bot.inventory.unequip(name)
            if not ok then
                return false, "could not unequip " .. name .. ": "
                    .. tostring(err)
            end
            local spent = 0
            while bot.inventory.count(name, "equipped") > 0
                and spent < 5000 do
                spent = spent + bot.wait(100)
            end
            counts = bagCounts()
        end
        if countOf(counts, name) < 1 then
            bot.inventory.ensureBank()
            if not bankCounts then
                bankCounts = bot.inventory.counts(UNIS, "bank")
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

local function returnPass(targets, counts, boss)
    local choice = nil
    for _, name in ipairs(RETURN_CHOICES) do
        local max = targetMax(targets, name)
        if max and countOf(counts, name) < max then
            choice = name
            break
        end
    end
    if not choice then return true end
    local ready, readyErr = unisReady()
    if readyErr then return false, readyErr end
    if not ready then return true end
    local want = countOf(counts, choice) + 1
    local ok, err = Supplies.spinReturnFor(choice, want, boss)
    if not ok then return false, err end
    print("Reagent Farm: Swindle's Return paid " .. choice)
    return true
end

-- One Bone Dust Reagent turn-in: 25 dust pays one Tainted Gem.
local function boneDustConvert()
    local q, err = ensureQuest(BONE_DUST_QUEST)
    if not q then return false, err end
    local before = bot.inventory.count("Tainted Gem")
    local turned, turnErr = Shared.turnIn(q, { wait_rewards = false })
    if not turned then
        return false, "quest " .. BONE_DUST_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not Shared.waitFor("Tainted Gem", before + 1, { timeout = 10000 }) then
        return false, "Tainted Gem did not arrive after quest "
            .. BONE_DUST_QUEST .. " turn-in"
    end
    return true
end

-- Farms one Bone Dust set per cycle (when Tainted Gem is targeted and
-- under cap), then converts every complete set held. A failed pass
-- logs and skips, like the Drudgen pass, so the wheel loop carries on.
local function boneDustPass(targets, counts)
    local max = targetMax(targets, "Tainted Gem")
    if not max or countOf(counts, "Tainted Gem") >= max then return true end
    Shared.ensureBag(BONE_DUST, BONE_DUST_PER_GEM)
    if bot.inventory.count(BONE_DUST) < BONE_DUST_PER_GEM then
        bot.drop.add(BONE_DUST)
        local hunted, huntErr = Shared.huntInCell("battleunderb", "Enter",
            "Spawn", nil, BONE_DUST, BONE_DUST_PER_GEM,
            { timeout = false })
        if not hunted then
            print("Reagent Farm: Bone Dust hunt failed: "
                .. tostring(huntErr) .. ", skipping Bone Dust pass")
            return true
        end
    end
    while bot.inventory.count(BONE_DUST) >= BONE_DUST_PER_GEM
        and bot.inventory.count("Tainted Gem") < max do
        local converted, convertErr = boneDustConvert()
        if not converted then
            print("Reagent Farm: Bone Dust Reagent failed: "
                .. tostring(convertErr) .. ", skipping Bone Dust pass")
            return true
        end
    end
    return true
end

local function ensureInBag(item, qty)
    if bot.inventory.count(item) >= (qty or 1) then return true end
    Shared.ensureBag(item, qty or 1)
    return bot.inventory.count(item) >= (qty or 1)
end

local function ensureTendurrr()
    if bot.inventory.count(TENDURRR) > 0 then return true end
    bot.inventory.ensureBank()
    if bot.inventory.count(TENDURRR, "bank") > 0 then
        return Shared.ensureBag(TENDURRR, 1)
    end
    if bot.inventory.count(TENDURRR, "house") > 0 then
        return false, "move Tendurrr The Assistant to your inventory"
    end
    print("Reagent Farm: hunting Tendurrr The Assistant")
    local ok, err = Shared.huntInCell("tercessuinotlim", "m2", "Left",
        nil, TENDURRR, 1)
    if not ok then
        return false, "Tendurrr The Assistant hunt failed: "
            .. tostring(err)
    end
    return bot.inventory.count(TENDURRR) > 0
end

-- Seal of Light comes from the daily quest 3826, which the chain quest
-- 3824 opens. Answers false when today's daily is already spent, so the
-- Drudgen pass can skip instead of farming ingredients it cannot spend.
local function ensureSealOfLight()
    if Shared.ensureBag(SEAL_OF_LIGHT, 1) then return true end
    local q = bot.quest(SEAL_QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. SEAL_QUEST .. " did not load: "
            .. tostring(why)
    end
    if q.isCompleted() then
        return false, "daily " .. SEAL_QUEST .. " is already done today"
    end
    Shared.updateChain(SEAL_CHAIN_QUEST)
    local accepted, err = q.accept()
    if not accepted then
        local text = tostring(err):lower()
        if q.status() == "completed"
            or text:find("already completed", 1, true)
            or text:find("today", 1, true)
            or text:find("tomorrow", 1, true)
            or text:find("once a day", 1, true)
            or text:find("daily", 1, true) then
            return false, "daily " .. SEAL_QUEST
                .. " is not available now"
        end
        return false, "daily " .. SEAL_QUEST .. " did not accept: "
            .. tostring(err)
    end
    local hunted, huntErr = Shared.huntMonster("alteonbattle",
        "Ultra Chaos Alteon", "Alteon Defeated", 1, { quest = q })
    if not hunted then return false, huntErr end
    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        return false, "daily " .. SEAL_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    return bot.inventory.count(SEAL_OF_LIGHT) > 0
end

local function ensureApprovalAndFavor()
    Shared.ensureBag(APPROVAL, 50)
    Shared.ensureBag(FAVOR, 50)
    bot.drop.add({ APPROVAL, FAVOR })
    if bot.inventory.count(APPROVAL) < 50 then
        local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left",
            nil, APPROVAL, 50)
        if not ok then
            return false, "Nulgath's Approval hunt failed: "
                .. tostring(err)
        end
    end
    if bot.inventory.count(FAVOR) < 50 then
        local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left",
            nil, FAVOR, 50)
        if not ok then
            return false, "Archfiend's Favor hunt failed: "
                .. tostring(err)
        end
    end
    return true
end

local function ensureFiendSeals()
    if Shared.ensureBag(FIEND_SEAL, 10) then return true end
    local q, err = Shared.acceptQuest(FIEND_SEAL_QUEST)
    if not q then
        return false, "quest " .. FIEND_SEAL_QUEST .. " did not accept: "
            .. tostring(err)
    end
    local ok, huntErr = Shared.huntWithCheckpoint({
        map = "shadowblast",
        monster = "Legion Fenrir",
        item = FIEND_SEAL,
        qty = 10,
    }, { timeout = false })
    if not ok then
        return false, "Fiend Seal hunt failed: " .. tostring(huntErr)
    end
    return bot.inventory.count(FIEND_SEAL) >= 10
end

-- One Assisting Drudgen turn-in for the cycle's reagent. The quest needs
-- the Drudgen and Tendurrr pets and the Twin Blade in the bag, members
-- only, and Skua's AssistingDrudgen farm stands down quietly when any of
-- that is missing, so a pass that cannot run logs why and the farm carries
-- on with Versus, Wheel and Return.
local function drudgenPass(target)
    if not target then return true end
    if not engine.player.upgraded then
        print("Reagent Farm: Assisting Drudgen is members only, skipping")
        return true
    end
    if not ensureInBag(DRUDGEN_PET, 1) then
        print("Reagent Farm: " .. DRUDGEN_PET .. " not in the bag, "
            .. "skipping Assisting Drudgen")
        return true
    end
    if not ensureInBag(TWIN_BLADE, 1) then
        print("Reagent Farm: " .. TWIN_BLADE .. " not in the bag, "
            .. "skipping Assisting Drudgen")
        return true
    end
    local ok, err = ensureTendurrr()
    if not ok then
        print("Reagent Farm: " .. tostring(err)
            .. ", skipping Assisting Drudgen")
        return true
    end
    ok, err = ensureSealOfLight()
    if not ok then
        print("Reagent Farm: " .. tostring(err)
            .. ", skipping Assisting Drudgen")
        return true
    end

    local q, acceptErr = Shared.acceptQuest(DRUDGEN_QUEST)
    if not q then
        print("Reagent Farm: quest " .. DRUDGEN_QUEST
            .. " did not accept (" .. tostring(acceptErr)
            .. "), skipping Assisting Drudgen")
        return true
    end

    local function fail(what)
        print("Reagent Farm: " .. what
            .. ", skipping Assisting Drudgen today")
        return true
    end

    if not Shared.ensureBag(SECRET, 1) then
        local hunted, huntErr = Shared.huntMonster("willowcreek",
            "Hidden Spy", SECRET, 1)
        if not hunted then
            return fail("The Secret 1 hunt failed: " .. tostring(huntErr))
        end
    end
    if not Shared.ensureBag(ESSENCE, 20) then
        local hunted, huntErr = Shared.huntInCell(
            "tercessuinotlim", "m2", "Left", "Dark Makai", ESSENCE, 20,
            { timeout = false })
        if not hunted then
            return fail("Essence of Nulgath hunt failed: "
                .. tostring(huntErr))
        end
    end
    ok, err = ensureApprovalAndFavor()
    if not ok then return fail(tostring(err)) end
    if not Shared.ensureBag(CUBES, 50) then
        local hunted, huntErr = Shared.huntInCell("boxes", "Fort2",
            "Left", nil, CUBES, 50)
        if not hunted then
            return fail("Cubes hunt failed: " .. tostring(huntErr))
        end
    end
    ok, err = ensureFiendSeals()
    if not ok then return fail(tostring(err)) end

    local before = bot.inventory.count(target.name)
    local turned, turnErr = Shared.turnIn(q, {
        choice = target.name, wait_rewards = false,
    })
    if not turned then
        return fail("quest " .. DRUDGEN_QUEST .. " turn-in failed: "
            .. tostring(turnErr))
    end
    local expected = before + (DRUDGEN_GAINS[target.name] or 0)
    if expected > target.max then expected = target.max end
    if expected > before
        and not Shared.waitFor(target.name, expected, { timeout = 10000 }) then
        return fail(target.name .. " did not arrive after the turn-in")
    end
    print("Reagent Farm: Assisting Drudgen paid " .. target.name)
    return true
end

local function nextDrudgenTarget(targets, counts)
    for _, target in ipairs(targets) do
        if DRUDGEN_GAINS[target.name]
            and countOf(counts, target.name) < target.max then
            return target
        end
    end
    return nil
end

-- Farms the selected reagents to their caps in the bag. opts.reagent is
-- "All" or one target name, opts.boss a Relic of Chaos boss name, and
-- opts.drudgen (default true) gates the daily Assisting Drudgen pass.
function M.farm(opts)
    opts = opts or {}
    local targets = targetsFor(opts.reagent or "All")
    if not targets then
        return false, "unknown Reagent: " .. tostring(opts.reagent)
    end
    local boss = opts.boss or "Escherion"
    if not Relic.bosses[boss] then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end

    local drops = {}
    for _, target in ipairs(targets) do drops[#drops + 1] = target.name end
    for _, name in ipairs(UNIS) do drops[#drops + 1] = name end
    drops[#drops + 1] = "Receipt of Swindle"
    drops[#drops + 1] = BONE_DUST
    bot.drop.add(drops)

    local state = { versusBlocked = false, drudgenTried = false }
    local counts = bagCounts()
    print("Reagent Farm: " .. progress(targets, counts)
        .. " | Relic from " .. boss
        .. (Relic.cragPetUsable() and ", Versus when the Crag pet is held" or ""))

    local lastSnapshot = nil
    local stallCycles = 0
    local cycles = 0
    while not allMaxed(targets, counts) do
        local nowSnapshot = snapshot(targets, counts)
        if nowSnapshot == lastSnapshot then
            stallCycles = stallCycles + 1
            if stallCycles >= 300 then
                return false, "no progress in 300 cycles (" .. progress(targets, counts)
                    .. "); the bag may be full"
            end
        else
            stallCycles = 0
            lastSnapshot = nowSnapshot
        end

        if opts.drudgen ~= false and not state.drudgenTried then
            state.drudgenTried = true
            drudgenPass(nextDrudgenTarget(targets, counts))
            counts = bagCounts()
        end

        local ok, err = getRelics(boss, state)
        if not ok then return false, err end
        ok, err = spinWheel()
        if not ok then return false, err end
        counts = bagCounts()
        ok, err = returnPass(targets, counts, boss)
        if not ok then return false, err end
        counts = bagCounts()
        ok, err = boneDustPass(targets, counts)
        if not ok then return false, err end
        counts = bagCounts()

        cycles = cycles + 1
        if cycles % 25 == 0 then
            print("Reagent Farm: " .. progress(targets, counts))
        end
        bot.wait(250)
    end
    return true
end

function M.main()
    local reagent = input("Reagent", "All")
    local boss = input("Relic of Chaos boss", "Escherion")
    local drudgen = input("Assisting Drudgen", "Yes") ~= "No"

    local counts = bagCounts()
    local targets = targetsFor(reagent)
    if targets and allMaxed(targets, counts) then
        print("Reagent Farm: already maxed (" .. progress(targets, counts) .. ")")
        return true
    end

    local ok, err = M.farm({
        reagent = reagent, boss = boss, drudgen = drudgen,
    })
    if not ok then
        print("Reagent Farm: " .. tostring(err))
        return false
    end
    print("Reagent Farm: done (" .. progress(targetsFor(reagent), bagCounts()) .. ")")
    return true
end

if IS_MAIN then
    M.main()
end

return M
