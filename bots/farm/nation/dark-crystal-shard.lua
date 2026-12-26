--- name: Dark Crystal Shard
--- keywords: dark crystal shard, dark crystal shards, darkcrystalshards, dcs, crystal shard, nulgath, nation, contract exchange, drudgen the assistant, supplies, swindle's return policy
--- select[Method]: Auto, Contract Exchange, Supplies
--- input[Quantity]: number, 1000
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- Dark Crystal Shard, a 1000-stack Nation material, ported from
-- CoreNation.FarmDarkCrystalShard (Nation/Materials/DarkCrystalShards.cs).
--
-- Contract Exchange (870, needs Drudgen the Assistant): Unidentified 13
-- x1 and a Blade Master Rune from Shadow of Nulgath in
-- tercessuinotlim per turn-in, Dark Crystal Shard x4 chosen (wiki:
-- Drudgen the Assistant's Quests). Unidentified 13s are farmed with
-- bots/farm/nation/unidentified-13.
-- Supplies: Supplies.ensureMaterial (Swindle's Return Policy with its
-- Bonus Deal pet, then the New Worlds pet quest, then spinning
-- Supplies), the same chain every other Nation script uses for this
-- material.
-- Auto: Contract Exchange when Drudgen is in the bag, bank or
-- equipped, else Supplies.
--
-- Skua's Void Knight Sword Quest and Essence of Defeat Reagent (570)
-- legs, and the tercessuinotlim merge row (Unidentified 10 x50 and
-- Receipt of Swindle x3 for 10), are not ported as methods.
--
-- M.farm(quantity, opts) farms up to quantity in the bag; opts takes
-- method and boss with the same values as the selects below.
-- Fights with the equipped class, like the other Nation farms.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")

local SHARD = "Dark Crystal Shard"
local SHARD_MAX = 1000
local SHARD_PER_CONTRACT = 4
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
    bot.drop.add(SHARD)
    while bot.inventory.count(SHARD) < target do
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
        local turned, turnErr = turnInFor(q, SHARD, SHARD,
            SHARD_PER_CONTRACT, SHARD_MAX)
        if not turned then return false, turnErr end
        print("Dark Crystal Shard: Contract Exchange "
            .. bot.inventory.count(SHARD) .. "/" .. target)
        bot.wait(250)
    end
    return true
end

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

-- Farms Dark Crystal Shards up to quantity in the bag (clamped to
-- the 1000 stack). opts.method: Auto, Contract Exchange or Supplies.
-- opts.boss: a Relic of Chaos boss name, used when spinning Supplies
-- and when farming Unidentified 13s for Contract Exchange.
function M.farm(quantity, opts)
    opts = opts or {}
    quantity = math.floor(tonumber(quantity) or SHARD_MAX)
    if quantity < 1 then quantity = 1 end
    if quantity > SHARD_MAX then quantity = SHARD_MAX end

    local method = opts.method or "Auto"
    if method == "Auto" then method = autoMethod() end
    local boss = opts.boss or "Escherion"

    if bot.inventory.count(SHARD) >= quantity then return true end

    if method == "Contract Exchange" then
        return farmContract(quantity, boss)
    elseif method == "Supplies" then
        return Supplies.ensureMaterial(SHARD, quantity, boss)
    end
    return false, "unknown Method: " .. tostring(method)
end

M.acquire = M.farm

function M.main()
    local quantity = math.floor(tonumber(input("Quantity", "1000")) or 1000)
    if quantity < 1 then quantity = 1 end
    if quantity > SHARD_MAX then quantity = SHARD_MAX end

    local method = input("Method", "Auto")
    if method == "Auto" then
        method = autoMethod()
        print("Dark Crystal Shard: using " .. method)
    end

    local have = bot.inventory.count(SHARD)
    if have >= quantity then
        print("Dark Crystal Shard: already have " .. have .. "/" .. quantity)
        return true
    end
    print("Dark Crystal Shard: " .. method .. ", " .. have .. "/" .. quantity)

    local ok, err = M.farm(quantity, {
        method = method,
        boss = input("Relic of Chaos boss", "Escherion"),
    })
    if not ok then
        print("Dark Crystal Shard: " .. tostring(err))
        return false
    end
    print("Dark Crystal Shard: done "
        .. bot.inventory.count(SHARD) .. "/" .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
