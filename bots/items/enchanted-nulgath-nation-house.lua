--- name: Enchanted Nulgath Nation House
--- keywords: enchanted nulgath nation house, ennh, nulgath nation house, house, tercessuinotlim, pink star diamond, musgravite, cemaros amethyst
--- select[Relic of Chaos boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- Enchanted Nulgath Nation House, ported from
-- Nation/Various/EnchantedNulgathNationHouse.cs (GetENNH): farm
-- the base Nulgath Nation House turn-in (quest 4779), then buy a
-- Pink Star Diamond of Nulgath (tercessuinotlim 1951, 6 Receipts
-- of Swindle), hunt 2 Musgravite of Nulgath off Ancient Chests in
-- the Time Library, and buy the enchanted house at archportal
-- 1211. Item costs cross-checked on the wiki's Cemaros' Amethyst,
-- Pink Star Diamond of Nulgath and Musgravite pages
-- (tools/aqw-wiki): the Amethyst needs Chaos rank 2, the
-- Necronomicon DoomWood rank 10.
--
-- Nation materials ride the existing farms: Supplies spins for
-- Uni10, the voucher, Diamond, Dark Crystal Shard, Tainted Gem,
-- Blood Gem and Receipts; Unidentified 13, Totem and Gem use
-- their own modules. Nulgath's Approval is hunted in evilwarnul
-- (Skua's ApprovalAndFavor drop cell). Aluminum comes from the
-- Mine Crafting daily, so a spent day stops the run capped;
-- rerunning tomorrow resumes from the bag and bank. House items
-- land in house storage, so arrivals are polled with owns()
-- (all locations) instead of a bag count.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local MineCrafting = require("lib.minecrafting")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Gem = require("bots.farm.nation.gem-of-nulgath")
local DoomwoodRep = require("bots.rep.doomwood")
local ChaosRep = require("bots.rep.chaos")
local GoldFarm = require("bots.farm.gold-farm")

local ENCHANTED = "Enchanted Nulgath Nation House"
local BASE_HOUSE = "Nulgath Nation House"
local NECRONOMICON = "NUE Necronomicon"
local CHAOS_RANK = 2
local DOOMWOOD_RANK = 10
local NECRONOMICON_GOLD = 999

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function have(item, qty)
    return bot.inventory.count(item) >= (qty or 1)
end

local function runSteps(steps)
    for _, step in ipairs(steps) do
        local ok, err, capped = step()
        if not ok then return false, err, capped end
    end
    return true
end

local function huntStep(step)
    if step.cell then
        local ok, err = Shared.huntInCell(step.map, step.cell,
            step.pad or "Left", step.monster, step.item, step.qty or 1,
            { timeout = false })
        if not ok then return false, err end
        return true
    end
    local ok, err = Shared.huntMonster(step.map, step.monster, step.item,
        step.qty or 1, { timeout = false })
    if not ok then return false, err end
    return true
end

-- Like Shared.buyAndWait, but arrivals are polled across all
-- owned locations: house items land in house storage, not the bag.
local function buyAndOwn(shopId, map, item, qty)
    qty = qty or 1
    local shop = bot.shop(shopId, map)
    local opened = pcall(function() shop:open() end)
    if opened then
        local rowOk, row = pcall(function() return shop:row(item) end)
        if rowOk and row and row.turnin then
            local stack = row.qty and row.qty > 0 and row.qty or 1
            local merges = math.ceil(qty / stack)
            for _, need in ipairs(row.turnin) do
                Shared.ensureBag(need.item_id, need.qty * merges)
            end
        end
    end
    local called, bought, err = pcall(function() return shop:buy(item, qty) end)
    if not called then
        return false, "shop " .. shopId .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    local spent = 0
    while not bot.inventory.owns(item) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(item) then
        return false, tostring(item) .. " did not arrive after buying it"
    end
    return true
end

local function chaosRanked()
    if (bot.faction("Chaos").rank or 0) >= CHAOS_RANK then return true end
    if not ChaosRep.main(CHAOS_RANK) then return false end
    return (bot.faction("Chaos").rank or 0) >= CHAOS_RANK
end

local function doomWoodRanked()
    if bot.faction("DoomWood").rank >= DOOMWOOD_RANK then return true end
    if not DoomwoodRep.main(DOOMWOOD_RANK) then return false end
    return bot.faction("DoomWood").rank >= DOOMWOOD_RANK
end

local function material(item, qty, boss)
    return Supplies.ensureMaterial(item, qty, boss)
end

-- The base Nulgath Nation House turn-in (quest 4779) behind the
-- enchanted buy, exported for Dirtlickers, whose Iron Dreadsaw
-- row spends the base house itself.
local function ensureBaseHouse(boss)
    if bot.inventory.owns(BASE_HOUSE) then return true end
    do
        local ok, err, capped = runSteps({
            function() return material("Unidentified 10", 400, boss) end,
            function()
                local r1, r2 = Uni13.farmUni13(1, {})
                if r1 ~= true then
                    return false, r2 or "Unidentified 13 farm failed"
                end
                return true
            end,
            function()
                return material("Voucher of Nulgath (non-mem)", 1, boss)
            end,
            function() return material("Diamond of Nulgath", 300, boss) end,
            function() return material("Dark Crystal Shard", 250, boss) end,
            function()
                local r1, r2 = Totem.farm(30, {})
                if r1 ~= true then
                    return false, r2 or "Totem farm failed"
                end
                return true
            end,
            function()
                local r1, r2 = Gem.farm(150, {})
                if r1 ~= true then
                    return false, r2 or "Gem of Nulgath farm failed"
                end
                return true
            end,
            function() return material("Tainted Gem", 200, boss) end,
            function()
                return material("Blood Gem of the Archfiend", 100, boss)
            end,
            function()
                if have("Nulgath's Approval", 1000) then return true end
                bot.drop.add("Nulgath's Approval")
                print("EnchantedNulgathNationHouse: hunting "
                    .. "Nulgath's Approval in evilwarnul")
                local hunted, huntErr = huntStep({
                    map = "evilwarnul", cell = "r9", pad = "Left",
                    item = "Nulgath's Approval", qty = 1000,
                })
                if not hunted then return false, huntErr end
                return true
            end,
            function()
                if have("Cemaros' Amethyst") then return true end
                if not chaosRanked() then
                    return false, "Chaos reputation did not reach rank "
                        .. CHAOS_RANK .. " for Cemaros' Amethyst"
                end
                return Shared.buyAndWait(776, "mountdoomskull",
                    "Cemaros' Amethyst")
            end,
            function()
                return MineCrafting.ensure("Aluminum", 1)
            end,
            function()
                if Shared.ensureBag(NECRONOMICON, 1) then return true end
                if not doomWoodRanked() then
                    return false, "DoomWood reputation did not reach rank "
                        .. DOOMWOOD_RANK .. " for the Necronomicon"
                end
                if (tonumber(engine.player.gold) or 0) < NECRONOMICON_GOLD then
                    GoldFarm.farm(NECRONOMICON_GOLD)
                end
                return Shared.buyAndWait(277, "lightguard", NECRONOMICON)
            end,
        })
        if not ok then return false, err, capped end

        for _, need in ipairs({
            { "Unidentified 10", 400 }, { "Unidentified 13", 1 },
            { "Voucher of Nulgath (non-mem)", 1 },
            { "Diamond of Nulgath", 300 }, { "Dark Crystal Shard", 250 },
            { "Totem of Nulgath", 30 }, { "Gem of Nulgath", 150 },
            { "Tainted Gem", 200 }, { "Blood Gem of the Archfiend", 100 },
            { "Nulgath's Approval", 1000 }, { "Cemaros' Amethyst", 1 },
            { "Aluminum", 1 }, { NECRONOMICON, 1 },
        }) do
            Shared.ensureBag(need[1], need[2])
        end

        print("EnchantedNulgathNationHouse: turning in quest 4779 "
            .. "for the base house")
        ok, err = Class.runQuest(4779, {})
        if not ok then return false, err end
        local spent = 0
        while not bot.inventory.owns(BASE_HOUSE) and spent < 5000 do
            spent = spent + bot.wait(250)
        end
        if not bot.inventory.owns(BASE_HOUSE) then
            return false, BASE_HOUSE .. " did not arrive after quest 4779"
        end
    end
    return true
end

function M.getENNH(opts)
    opts = opts or {}
    local boss = opts.boss or "Escherion"

    if bot.inventory.owns(ENCHANTED) then
        print("EnchantedNulgathNationHouse: already owned")
        return true
    end

    local ok, err, capped = ensureBaseHouse(boss)
    if not ok then return false, err, capped end

    ok, err, capped = runSteps({
        function() return material("Receipt of Swindle", 6, boss) end,
        function()
            return Shared.buyAndWait(1951, "tercessuinotlim",
                "Pink Star Diamond of Nulgath")
        end,
        function()
            return huntStep({ map = "timelibrary", monster = "Ancient Chest",
                item = "Musgravite of Nulgath", qty = 2 })
        end,
        function() return buyAndOwn(1211, "archportal", ENCHANTED) end,
    })
    if not ok then return false, err, capped end

    print("EnchantedNulgathNationHouse: acquired")
    return true
end

M.acquire = M.getENNH

function M.getNationHouse(opts)
    opts = opts or {}
    return ensureBaseHouse(opts.boss or "Escherion")
end

function M.main()
    local ok, err, capped = M.getENNH({
        boss = input("Relic of Chaos boss", "Escherion"),
    })
    if not ok then
        print("EnchantedNulgathNationHouse: " .. tostring(err))
        print("EnchantedNulgathNationHouse: not acquired")
        return capped == true
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
