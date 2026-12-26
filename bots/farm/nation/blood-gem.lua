--- name: Blood Gem of the Archfiend
--- keywords: blood gem, blood gem of the archfiend, bloodgem, nation, nulgath, contract exchange, drudgen the assistant, supplies, swindle's return policy
--- select[Method]: Auto, Contract Exchange, Supplies, Bloody Chaos
--- input[Quantity]: number, 100
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- Blood Gem of the Archfiend, a 100-stack Nation material. Ported from
-- CoreNation.FarmBloodGem (Nation/Materials/BloodGem.cs).
--
-- Contract Exchange (870, needs Drudgen the Assistant): Unidentified 13
-- x1 and a Blade Master Rune from Shadow of Nulgath in
-- tercessuinotlim per turn-in, Blood Gem x1 chosen. Unidentified 13s
-- are farmed with bots/farm/nation/unidentified-13.
-- Supplies: Supplies.ensureMaterial (Swindle's Return Policy, then
-- the New Worlds pet quest). Blood Gem is not a Supplies wheel
-- reward, so there is no spin fallback beyond those two.
-- Auto: Contract Exchange when Drudgen is in the bag, bank or
-- equipped, else Supplies.
--
-- Bloody Chaos (7816, Swindle Bilk): Escherion's Helm, the Shattered
-- Legendary Sword of Dragon Control from Vath, and 200 Hydra Scale
-- Pieces per turn-in, for Blood Gem x1/x2 by roll (x2/x4 while the
-- drop boost runs). Needs level 80 for the Hydra Head 85 hunt.
-- Skua's Void Knight Sword Quest method is not ported.
--
-- M.farm(quantity, opts) farms up to quantity in the bag; opts takes
-- method and boss with the same values as the selects below.
-- Fights with the equipped class, like the other Nation farms.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")

local BLOOD_GEM = "Blood Gem of the Archfiend"
local BLOOD_MAX = 100
local BLOOD_PER_CONTRACT = 1
local UNI13 = "Unidentified 13"
local DRUDGEN = "Drudgen the Assistant"
local RUNE = "Blade Master Rune"

local CONTRACT_QUEST = 870
local BLOODY_CHAOS_QUEST = 7816
local BLOODY_CHAOS_MIN_LEVEL = 80
local HELM = "Escherion's Helm"
local SHATTERED_SWORD = "Shattered Legendary Sword of Dragon Control"
local SCALES = "Hydra Scale Piece"
local SCALES_PER_TURNIN = 200
local HYDRA_HEAD = "Hydra Head 85"
local VATH_TIMEOUT = 600000

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ensureInBag(item, qty)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    Shared.ensureBag(item, qty)
    if bot.inventory.count(item) >= qty then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(item)
        if not ok then
            return false, "could not unequip " .. item .. ": " .. tostring(err)
        end
        local spent = 0
        while bot.inventory.count(item) < qty and spent < 5000 do
            spent = spent + bot.wait(100)
        end
    end
    if bot.inventory.count(item) >= qty then return true end
    return false, "only " .. bot.inventory.count(item) .. "/" .. qty .. " "
        .. item .. " in the bag"
end

local function acceptQuest(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if q.isAccepted() then return q end
    local accepted, acceptErr = q.accept()
    if not accepted then
        return nil, "quest " .. id .. " did not accept: "
            .. tostring(acceptErr)
    end
    return q
end

local function turnInFor(q, choice, item, gain, cap)
    local before = bot.inventory.count(item)
    local ok, err = q.turnIn(choice)
    if not ok then
        return false, "quest " .. q.id .. " turn-in failed: " .. tostring(err)
    end
    local expected = before + gain
    if cap and expected > cap then expected = cap end
    if not Shared.waitFor(item, expected) then
        return false, item .. " did not arrive after quest " .. q.id
    end
    return true
end

local function farmContract(target, boss)
    local petOk, petErr = ensureInBag(DRUDGEN, 1)
    if not petOk then
        local hint = ""
        if bot.inventory.count(DRUDGEN, "house") > 0 then
            hint = " (in house storage; move Drudgen the Assistant"
                .. " to your bag or bank)"
        end
        return false, "Drudgen the Assistant required: "
            .. tostring(petErr) .. hint
    end
    bot.drop.add(BLOOD_GEM)
    while bot.inventory.count(BLOOD_GEM) < target do
        if bot.inventory.count(UNI13) < 1 then
            local ok, err = Uni13.farmUni13(3, { boss = boss })
            if not ok then
                return false, "Unidentified 13 farm failed: "
                    .. tostring(err)
            end
        end
        local q, err = acceptQuest(CONTRACT_QUEST)
        if not q then return false, err end
        local hunted, huntErr = Shared.huntInCell(
            "tercessuinotlim", "m4", "Top", "Shadow of Nulgath", RUNE, 1,
            { quest = q })
        if not hunted then return false, huntErr end
        local turned, turnErr = turnInFor(q, BLOOD_GEM, BLOOD_GEM,
            BLOOD_PER_CONTRACT, BLOOD_MAX)
        if not turned then return false, turnErr end
        print("Blood Gem: Contract Exchange "
            .. bot.inventory.count(BLOOD_GEM) .. "/" .. target)
        bot.wait(250)
    end
    return true
end

-- Bloody Chaos, ported from CoreNation.BloodyChaos: gather the
-- three turn-in items, then let Shared.cycleQuest accept 7816,
-- turn in, and repeat until the Blood Gem count reaches the
-- target. The reward rolls x1/x2 (x2/x4 boosted), which
-- cycleQuest already handles.

local function nameKey(text)
    return tostring(text or ""):lower()
end

local function huntHelm()
    bot.combat.rules("Escherion", "rules.escherion")
    return Shared.huntInCell("escherion", "Boss", "Left", "Escherion",
        HELM, 1, { timeout = false })
end

-- Vath is guarded by the stalagbite (MapID 8) in r2: kill it first
-- whenever it stands, then Vath (MapID 7), until the shattered
-- sword lands. Bounded so a class that cannot kill them stops
-- instead of spinning (the arch-doomknight shape).
local function huntVathShattered()
    if bot.inventory.count(SHATTERED_SWORD) >= 1 then return true end
    bot.drop.add(SHATTERED_SWORD)
    local arrived = bot.travel("stalagbite", "r2", "Left")
    if arrived == false then
        return false, "could not join stalagbite"
    end
    bot.checkpoint()
    local started = engine.now()
    while bot.inventory.count(SHATTERED_SWORD) < 1 do
        if engine.now() - started >= VATH_TIMEOUT then
            bot.checkpoint(nil)
            return false, "Vath hunt timed out after " .. VATH_TIMEOUT
                .. " ms holding " .. bot.inventory.count(SHATTERED_SWORD)
                .. " " .. SHATTERED_SWORD
        end
        if nameKey(bot.cell()) ~= "r2" then
            if bot.travel("stalagbite", "r2", "Left") == false then
                bot.checkpoint(nil)
                return false, "could not reach stalagbite r2"
            end
            bot.checkpoint()
        end
        if bot.monster(8) then
            bot.kill(8, { timeout = 120000 })
        elseif bot.monster(7) then
            bot.kill(7, { timeout = 180000 })
            bot.drop.pickup({ SHATTERED_SWORD })
        else
            bot.wait(500)
        end
    end
    bot.checkpoint(nil)
    return true
end

local function huntScales()
    return Shared.huntMonster("hydrachallenge", HYDRA_HEAD, SCALES,
        SCALES_PER_TURNIN, { timeout = false })
end

-- A banked, housed or worn copy counts toward the turn-in once
-- drawn into the bag; hunt only what is still missing.
local function ensureIngredient(item, qty, hunt)
    if bot.inventory.count(item) >= qty then return true end
    ensureInBag(item, qty)
    if bot.inventory.count(item) >= qty then return true end
    return hunt()
end

local function harvestBloodyChaos()
    local ok, err = ensureIngredient(HELM, 1, huntHelm)
    if not ok then return false, err end
    ok, err = ensureIngredient(SHATTERED_SWORD, 1, huntVathShattered)
    if not ok then return false, err end
    ok, err = ensureIngredient(SCALES, SCALES_PER_TURNIN, huntScales)
    if not ok then return false, err end
    print("Blood Gem: Bloody Chaos ingredients ready, turning in ("
        .. bot.inventory.count(BLOOD_GEM) .. " Blood Gem)")
    return true
end

local function farmBloodyChaos(target)
    if (tonumber(engine.player.level) or 0) < BLOODY_CHAOS_MIN_LEVEL then
        return false, "Bloody Chaos needs level " .. BLOODY_CHAOS_MIN_LEVEL
            .. " (Hydra Head 85)"
    end
    bot.drop.add(BLOOD_GEM)
    return Shared.cycleQuest(BLOODY_CHAOS_QUEST, BLOOD_GEM, target, nil,
        harvestBloodyChaos)
end

-- Contract Exchange needs the pet in the bag. A copy in house storage
-- counts as owned but cannot be drawn into the bag, so Auto only
-- picks Contract Exchange when the pet is in the bag, bank or equipped.
local function drudgenUsable()
    bot.inventory.ensureBank()
    return bot.inventory.count(DRUDGEN) > 0
        or bot.inventory.count(DRUDGEN, "bank") > 0
        or bot.inventory.count(DRUDGEN, "equipped") > 0
end

local function autoMethod()
    if drudgenUsable() then return "Contract Exchange" end
    return "Supplies"
end

-- Farms Blood Gems up to quantity in the bag (clamped to the 100
-- stack). opts.method: Auto, Contract Exchange, Supplies or
-- Bloody Chaos (opts.boss is unused for Bloody Chaos: its bosses
-- are fixed).
-- opts.boss: a Relic of Chaos boss name, used when spinning Supplies
-- and when farming Unidentified 13s for Contract Exchange.
function M.farm(quantity, opts)
    opts = opts or {}
    quantity = math.floor(tonumber(quantity) or BLOOD_MAX)
    if quantity < 1 then quantity = 1 end
    if quantity > BLOOD_MAX then quantity = BLOOD_MAX end

    local method = opts.method or "Auto"
    if method == "Auto" then method = autoMethod() end
    local boss = opts.boss or "Escherion"

    if bot.inventory.count(BLOOD_GEM) >= quantity then return true end

    if method == "Contract Exchange" then
        return farmContract(quantity, boss)
    elseif method == "Supplies" then
        return Supplies.ensureMaterial(BLOOD_GEM, quantity, boss)
    elseif method == "Bloody Chaos" then
        return farmBloodyChaos(quantity)
    end
    return false, "unknown Method: " .. tostring(method)
end

function M.main()
    local quantity = math.floor(tonumber(input("Quantity", "100")) or 100)
    if quantity < 1 then quantity = 1 end
    if quantity > BLOOD_MAX then quantity = BLOOD_MAX end

    local method = input("Method", "Auto")
    if method == "Auto" then
        method = autoMethod()
        print("Blood Gem: using " .. method)
    end

    local have = bot.inventory.count(BLOOD_GEM)
    if have >= quantity then
        print("Blood Gem: already have " .. have .. "/" .. quantity)
        return true
    end
    print("Blood Gem: " .. method .. ", " .. have .. "/" .. quantity)

    local ok, err = M.farm(quantity, {
        method = method,
        boss = input("Relic of Chaos boss", "Escherion"),
    })
    if not ok then
        print("Blood Gem: " .. tostring(err))
        return false
    end
    print("Blood Gem: done "
        .. bot.inventory.count(BLOOD_GEM) .. "/" .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
