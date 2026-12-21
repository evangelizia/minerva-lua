--- name: Relic of Chaos
--- keywords: relic of chaos, relic, chaos, escherion, ultra chaos alteon, hydra, nation, nulgath, material, tainted core, bamboozle vs drudgen, versus, 609
--- select[Boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90
--- select[Source]: Auto, Boss, Bamboozle vs Drudgen
--- input[Quantity]: number, 13

-- Relic of Chaos stacks to 13 and turns in for Supplies (2857). The Boss
-- source keeps Supplies accepted and hunts the selected boss. The
-- Bamboozle vs Drudgen source instead turns in quest 609: one Tainted Core
-- from the Tainted Elemental in evilmarsh buys one Relic, no boss fight.
-- It needs the Crag & Bamboozle pet in the bag (a banked copy is drawn
-- in), so Auto tries Versus first and falls back to the boss when the
-- pet is unusable or a Versus turn-in fails.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local RELIC = "Relic of Chaos"
local SUPPLIES_QUEST = 2857
local VERSUS_QUEST = 609
local TAINTED_CORE = "Tainted Core"
local CRAG_PET = 4845

M.STACK = 13

M.bosses = {
    Escherion = {
        map = "escherion",
        cell = "Boss",
        pad = "Left",
        monster = "Escherion",
        rules = "rules.escherion",
    },
    ["Ultra Chaos Alteon"] = {
        map = "ultraalteon",
        cell = "r10",
        pad = "Left",
        monster = "Ultra Chaos Alteon",
    },
    ["Hydra Head 90"] = {
        map = "hydrachallenge",
        cell = "h90",
        pad = "Left",
        monster = "Hydra Head 90",
    },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function resolve(boss)
    if type(boss) == "table" then return boss end
    return M.bosses[boss]
end

local function ensureQuest()
    local q = bot.quest(SUPPLIES_QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. SUPPLIES_QUEST .. " did not load: "
            .. tostring(why)
    end
    if q.isAccepted() then return q end
    local accepted, err = q.accept()
    if not accepted then
        return nil, "quest " .. SUPPLIES_QUEST .. " did not accept: "
            .. tostring(err)
    end
    return q
end

function M.ensureQuest()
    return ensureQuest()
end

function M.hunt(boss, qty, opts)
    qty = qty or 1
    local source = resolve(boss)
    if not source then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end
    if source.rules then
        bot.combat.rules(source.monster, source.rules)
    end
    local ok, err = Shared.huntInCell(source.map, source.cell, source.pad,
        source.monster, RELIC, qty, opts)
    if not ok then
        return false, "Relic of Chaos hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(RELIC) < qty then
        return false, "Relic of Chaos did not reach " .. qty
    end
    return true
end

function M.farm(boss, qty, opts)
    local source = resolve(boss)
    if not source then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end
    local q, err = ensureQuest()
    if not q then return false, err end
    return M.hunt(source, qty, opts)
end

-- The Crag & Bamboozle pet gates quest 609. A copy in the bank can be drawn
-- into the bag; one in house storage cannot, so Versus stays unusable then.
local function cragPetUsable()
    if bot.inventory.count(CRAG_PET) > 0 then return true end
    if bot.inventory.owns(CRAG_PET) then
        Shared.ensureBag(CRAG_PET, 1)
    end
    return bot.inventory.count(CRAG_PET) > 0
end

function M.cragPetUsable()
    return cragPetUsable()
end

local function farmOneVersusRelic()
    local q, err = Shared.acceptQuest(VERSUS_QUEST)
    if not q then return false, err end
    local hunted, huntErr = Shared.huntInCell(
        "evilmarsh", "End", "Left", "Tainted Elemental", TAINTED_CORE, 1,
        { quest = q })
    if not hunted then return false, huntErr end
    local before = bot.inventory.count(RELIC)
    local turned, turnErr = Shared.turnIn(q, { wait_rewards = false })
    if not turned then
        return false, "quest " .. VERSUS_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    local spent = 0
    while bot.inventory.count(RELIC) <= before and spent < 5000 do
        spent = spent + bot.wait(100)
    end
    if bot.inventory.count(RELIC) <= before then
        return false, RELIC .. " did not arrive after quest "
            .. VERSUS_QUEST
    end
    return true
end

-- Farms Relic of Chaos to qty in the bag through Bamboozle vs Drudgen
-- (609), one Tainted Core from the Tainted Elemental in evilmarsh per
-- turn-in. Fails before travelling when the Crag & Bamboozle pet is not
-- usable; a failure part-way keeps the Relics already farmed, so a caller
-- can top up from a boss.
function M.farmVersus(qty)
    qty = math.floor(tonumber(qty) or 1)
    if qty < 1 then qty = 1 end
    if qty > M.STACK then
        return false, RELIC .. " stacks to " .. M.STACK
            .. ", cannot reach " .. qty
    end
    if not cragPetUsable() then
        if bot.inventory.count(CRAG_PET, "house") > 0 then
            return false, "move the Crag & Bamboozle pet to your inventory"
        end
        return false, "Crag & Bamboozle pet required in the bag or bank"
    end
    while bot.inventory.count(RELIC) < qty do
        local ok, err = farmOneVersusRelic()
        if not ok then return false, err end
    end
    return true
end

-- Farms Relic of Chaos to qty in the bag from the source opts.source
-- selects: "Boss" hunts boss (a boss name or a M.bosses entry, the
-- default), "Bamboozle vs Drudgen" turns in quest 609, and "Auto" tries
-- Versus when the Crag pet is usable and tops up from the boss when a
-- Versus turn-in fails. Auto with no usable pet goes straight to the
-- boss without a line, so loop callers like Supplies can ask every
-- spin without spamming the log.
function M.farmRelics(boss, qty, opts)
    opts = opts or {}
    local relicSource = opts.source or "Boss"
    qty = math.floor(tonumber(qty) or 1)
    if qty < 1 then qty = 1 end
    if qty > M.STACK then
        return false, RELIC .. " stacks to " .. M.STACK
            .. ", cannot reach " .. qty
    end
    if relicSource == "Bamboozle vs Drudgen" then
        return M.farmVersus(qty)
    end
    if relicSource ~= "Boss" and relicSource ~= "Auto" then
        return false, "unknown Relic of Chaos source: "
            .. tostring(relicSource)
    end
    if not resolve(boss) then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end
    if relicSource == "Auto" and cragPetUsable() then
        local ok, err = M.farmVersus(qty)
        if ok then return true end
        print("Relic of Chaos: Versus unavailable ("
            .. tostring(err) .. "), falling back to the boss")
    end
    return M.farm(boss, qty)
end

function M.main()
    local boss = input("Boss", "Escherion")
    local source = input("Source", "Auto")
    local quantity = math.floor(tonumber(input("Quantity", "13")) or 13)
    if quantity < 1 then quantity = 1 end
    if quantity > M.STACK then quantity = M.STACK end
    if source ~= "Boss" and source ~= "Bamboozle vs Drudgen"
        and source ~= "Auto" then
        print("Relic of Chaos: unknown Source: " .. source)
        return false
    end
    if source ~= "Bamboozle vs Drudgen" and not M.bosses[boss] then
        print("Relic of Chaos: unknown Boss: " .. boss)
        return false
    end

    local have = bot.inventory.count(RELIC)
    if have >= quantity then
        print("Relic of Chaos: already have " .. have .. "/" .. quantity)
        return true
    end
    if source == "Bamboozle vs Drudgen" then
        print("Relic of Chaos: Bamboozle vs Drudgen, "
            .. have .. "/" .. quantity)
    else
        print("Relic of Chaos: " .. source .. " (" .. boss .. "), "
            .. have .. "/" .. quantity)
    end

    local ok, err = M.farmRelics(boss, quantity, { source = source })
    if not ok then
        print("Relic of Chaos: " .. tostring(err))
        return false
    end
    print("Relic of Chaos: done " .. bot.inventory.count(RELIC) .. "/"
        .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
