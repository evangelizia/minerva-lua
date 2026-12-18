--- name: Void Crystals (VHL)
--- keywords: void crystal a, void crystal b, void crystals, void highlord, vhl, nation, nulgath, tercessuinotlim, roentgenium
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- Void Crystal A and Void Crystal B, the two Tercessuinotlim shop items
-- (shop 1355) Void Highlord is bought with, ported from
-- CoreVHL.VHLCrystals in refs/skua-scripts. Crystal A takes 200
-- Unidentified 10, 200 Tainted Gem, 200 Dark Crystal Shard and 150 Gem
-- of Nulgath (Skua also farms 1 Unidentified 13 before the buys).
-- Crystal B takes 2 Elders' Blood, 15 Totem of Nulgath, 200 Diamond of
-- Nulgath and 30 Blood Gem of the Archfiend.
--
-- Elders' Blood is the gate for Crystal B: 2 are needed but the daily
-- pays 1 a day, so a run short on blood preps Crystal B's other mats
-- and stops instead of failing. M.farmCrystals then answers false with
-- a third value of true, and M.main reports the prep work as a normal
-- stopping point; the next day's run buys Crystal B. Skua's Sparrow's
-- Blood method (a second Elders' Blood through Assisting Crag and
-- Bamboozle, which exports no farm to call) is not ported.
--
-- M.farmCrystals(opts) farms both crystals into the bag when missing;
-- opts.boss is a Relic of Chaos boss name for the Supplies spins, with
-- the same values as the select above.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local EldersBlood = require("bots.dailies.elders-blood")
local Relic = require("bots.farm.materials.relic-of-chaos")
local Supplies = require("bots.farm.nation.supplies")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Uni13 = require("bots.farm.nation.unidentified-13")

local CRYSTAL_A = "Void Crystal A"
local CRYSTAL_B = "Void Crystal B"
local SHOP = 1355
local SHOP_MAP = "tercessuinotlim"
local ELDERS_NEEDED = 2

local A_MATS = {
    { item = "Unidentified 10", qty = 200 },
    { item = "Tainted Gem", qty = 200 },
    { item = "Dark Crystal Shard", qty = 200 },
    { item = "Gem of Nulgath", qty = 150 },
}

local B_MATS = {
    { item = "Diamond of Nulgath", qty = 200 },
    { item = "Blood Gem of the Archfiend", qty = 30 },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function buyCrystal(crystal)
    if Shared.ensureBag(crystal, 1) then return true end
    local before = bot.inventory.count(crystal)
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, SHOP_MAP):buy(crystal, 1)
    end)
    if not called then
        return false, "shop " .. SHOP .. " failed: " .. tostring(bought)
    end
    if not bought then
        return false, "could not buy " .. crystal .. ": " .. tostring(err)
    end
    if not Shared.waitFor(crystal, before + 1, { timeout = 10000 }) then
        return false, crystal .. " did not arrive after buying it"
    end
    return true
end

local function ensureCrystalA(boss)
    if Shared.ensureBag(CRYSTAL_A, 1) then return true end
    print("Void Crystals: farming materials for " .. CRYSTAL_A)
    for _, mat in ipairs(A_MATS) do
        local ok, err = Supplies.ensureMaterial(mat.item, mat.qty, boss)
        if not ok then return false, err end
    end
    local ok, err = buyCrystal(CRYSTAL_A)
    if not ok then return false, err end
    print("Void Crystals: " .. CRYSTAL_A .. " obtained")
    return true
end

local function ensureCrystalBMats(boss)
    local ok, err = Totem.farm(15)
    if not ok then return false, "Totem of Nulgath farm failed: "
        .. tostring(err) end
    for _, mat in ipairs(B_MATS) do
        ok, err = Supplies.ensureMaterial(mat.item, mat.qty, boss)
        if not ok then return false, err end
    end
    return true
end

local function ensureCrystalB(boss)
    if Shared.ensureBag(CRYSTAL_B, 1) then return true end
    print("Void Crystals: farming materials for " .. CRYSTAL_B)
    local bloodOk, bloodErr = EldersBlood.ensure(ELDERS_NEEDED)
    local ok, err = ensureCrystalBMats(boss)
    if not ok then return false, err end
    if not bloodOk then
        return false, "prepped mats for " .. CRYSTAL_B
            .. " but short on Elders' Blood ("
            .. bot.inventory.count("Elders' Blood") .. "/" .. ELDERS_NEEDED
            .. "): " .. tostring(bloodErr), true
    end
    ok, err = buyCrystal(CRYSTAL_B)
    if not ok then return false, err end
    print("Void Crystals: " .. CRYSTAL_B .. " obtained")
    return true
end

-- Farms Void Crystal A and B into the bag when missing. When Crystal B
-- is short on Elders' Blood, answers false, a reason, and true after
-- prepping its other mats; the next day's run buys it.
function M.farmCrystals(opts)
    opts = opts or {}
    local boss = opts.boss or "Escherion"
    if not Relic.bosses[boss] then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end

    Shared.ensureBag(CRYSTAL_A, 1)
    Shared.ensureBag(CRYSTAL_B, 1)
    if bot.inventory.count(CRYSTAL_A) >= 1
        and bot.inventory.count(CRYSTAL_B) >= 1 then
        return true
    end

    if not Tercessuinotlim.ensureUnlocked() then
        return false, "Tercessuinotlim not unlocked"
    end

    local ok, err = Uni13.farmUni13(1, { boss = boss })
    if not ok then
        return false, "Unidentified 13 farm failed: " .. tostring(err)
    end

    ok, err = ensureCrystalA(boss)
    if not ok then return false, err end

    local capped
    ok, err, capped = ensureCrystalB(boss)
    if not ok then return false, err, capped end
    return true
end

M.farm = M.farmCrystals

function M.main()
    local ok, err, capped = M.farmCrystals({
        boss = input("Relic of Chaos boss", "Escherion"),
    })
    if not ok then
        print("Void Crystals: " .. tostring(err))
        return capped == true
    end
    print("Void Crystals: done (A "
        .. bot.inventory.count(CRYSTAL_A) .. ", B "
        .. bot.inventory.count(CRYSTAL_B) .. ")")
    return true
end

if IS_MAIN then
    M.main()
end

return M
