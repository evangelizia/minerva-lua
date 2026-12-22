--- name: Blood Gem of the Archfiend
--- keywords: blood gem, blood gem of the archfiend, bloodgem, nation, nulgath, contract exchange, drudgen the assistant, supplies, swindle's return policy
--- select[Method]: Auto, Contract Exchange, Supplies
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
-- Skua's Void Knight Sword Quest, Bloody Chaos and Kiss the Void
-- methods are not ported.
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
-- stack). opts.method: Auto, Contract Exchange or Supplies.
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
