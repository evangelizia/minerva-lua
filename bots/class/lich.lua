--- name: Lich Class
--- select[Rank up to 10]: Yes, No
--- keywords: lich, class, necronomicon, klaatu, verata, nicto, grimskull trolling, lich war, colossal vordred, pristine skull

-- Lich class unlock, ported from Other/Classes/Lich.cs (LichClass)
-- in refs/skua-scripts: work the Lich War medal chain (slot 602)
-- to value 5, craft Klaatu's Necronomicon (10338), buy Nicto's
-- Necronomicon from the Colossal Wares merge (shop 2591,
-- moreskulls), buy Verata's Necronomicon at Grimskull Trolling
-- rank 10 (shop 2362, gaolcell), then turn in Lich Class (10339)
-- for the class item and rank it to 10.
--
-- Simplified from Skua: fights use the equipped class (bring a
-- solo-capable one), with none of Grimgaol's per-room rotations
-- or class swaps. Nicto's favors farm through the medal quests
-- directly (Skua registers both medal quests per side; here each
-- side cycles its basic medal quest). The favor items are
-- member-only drops.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local RankUp = require("bots.farm.rank-up-class")
local EvilRep = require("bots.rep.evil")
local DoomwoodRep = require("bots.rep.doomwood")
local GrimskullTrolling = require("bots.rep.grimskull-trolling")

local LABEL = "Lich"
local CLASS = "Lich"
local CLASS_ITEM = 94824
local KLAATU = "Klaatu's Necronomicon"
local VERATA = "Verata's Necronomicon"
local VERATA_SHOP_ITEM_ID = 60505
local NICto = "Nicto's Necronomicon"
local NICto_SHOP = 2591
local NICto_MAP = "moreskulls"
local BONE_DUST = "Bone Dust"
local BONE_DUST_QTY = 6666
local SAPPHIRE_ORB = "Sapphire Orb"
local SAPPHIRE_QTY = 113
local GRIM_FAVOR = "Grimskull's Favor"
local NOXUS_FAVOR = "Noxus' Favor"
local PRISTINE_SKULL = "Pristine Skull"
local VOUCHER_100K = "Gold Voucher 100k"

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ownedAll(item)
    return bot.inventory.owns(item)
end

local function ensureBagged(item, qty)
    if bot.inventory.count(item) >= (qty or 1) then return true end
    Shared.ensureBag(item, qty or 1)
    return bot.inventory.count(item) >= (qty or 1)
end

local function runQuest(id, steps, opts)
    local allOpts = { skipCompleted = false, register_rewards = true }
    for key, value in pairs(opts or {}) do allOpts[key] = value end
    local ok, err = Class.runQuest(id, steps, allOpts)
    if not ok then
        print(LABEL .. ": quest " .. id .. " failed: " .. tostring(err))
    end
    return ok
end

local function medalHunt(item, qty)
    return function()
        return Shared.huntInCell("lichwar", "r6", "Left", nil, item, qty,
            { timeout = false, temp = true })
    end
end

-- Slot 602 through value 5 on the Grimskull side: both medal
-- tiers, Mechro Cyborgs, both war bosses, Colossal Vordred.
local function lichWarChain()
    local chain = {
        { id = 10282, steps = {
            { map = "lichwar", cell = "r6", pad = "Left",
              item = "Grimskull War Medal", qty = 5 },
        } },
        { id = 10283, steps = {
            { map = "lichwar", cell = "r6", pad = "Left",
              item = "Mega Grimskull War Medal", qty = 3 },
        } },
        { id = 10280, steps = {
            { map = "lichwar", monster = "Mechro Cyborg",
              item = "Mechro Cyborg Slain", qty = 5 },
        } },
        { id = 10281, steps = {
            { map = "lichwar", monster = "Rax-goreless",
              item = "Rax-goreless Defeated", qty = 1 },
            { map = "lichwar", monster = "Armadeddon",
              item = "Armadeddon Defeated", qty = 1 },
        } },
        { id = 10287, steps = {
            { map = "lichwar", monster = "Colossal Vordred",
              item = "Colossal Vordred Defeated", qty = 1 },
        } },
    }
    for _, entry in ipairs(chain) do
        if not runQuest(entry.id, entry.steps) then return false end
    end
    return true
end

local function klaatuNecronomicon()
    if ownedAll(KLAATU) then return true end
    print(LABEL .. ": farming " .. KLAATU)
    -- Quest 10338 gates on DoomWood rank 10; the Shadow Lich shop
    -- row gates on Evil rank.
    if not DoomwoodRep.main(10) then
        print(LABEL .. ": DoomWood reputation did not reach rank 10")
        return false
    end
    if not EvilRep.main(10) then
        print(LABEL .. ": Evil reputation did not reach rank 10")
        return false
    end
    local ok = runQuest(10338, {
        { run = function()
            return Shared.buyAndWait(89, "shadowfall", "Shadow Lich", 1)
        end },
        { map = "darkoviaforest", monster = "Lich of the Stone",
          item = "Lich Of The Stone", qty = 1 },
        { map = "frozenlair", monster = "Legion Lich Lord",
          item = SAPPHIRE_ORB, qty = SAPPHIRE_QTY },
        { run = function()
            if ensureBagged(BONE_DUST, BONE_DUST_QTY) then return true end
            bot.drop.add(BONE_DUST)
            return Shared.huntInCell("battleunderb", "Enter", "Spawn",
                nil, BONE_DUST, BONE_DUST_QTY, { timeout = false })
        end },
        { map = "necroproject", collect = {
            { send = 14740, item = "Written Exam Completed", qty = 1 },
        } },
    })
    if not ok then return false end
    if not ownedAll(KLAATU) then
        bot.drop.pickup({ KLAATU })
        Shared.waitFor(KLAATU, 1, { timeout = 10000 })
    end
    if not ownedAll(KLAATU) then
        print(LABEL .. ": " .. KLAATU .. " did not arrive after quest 10338")
        return false
    end
    return true
end

local function farmFavor(questId, favor, medalItem, medalQty)
    if bot.inventory.count(favor) >= 776 then return true end
    bot.drop.add(favor)
    print(LABEL .. ": farming " .. favor .. " (holding "
        .. bot.inventory.count(favor) .. "/776)")
    return Shared.cycleQuest(questId, favor, 776, nil, medalHunt(medalItem, medalQty))
end

local function farmPristineSkulls(qty)
    if bot.inventory.count(PRISTINE_SKULL) >= qty then return true end
    local questId = engine.player.upgraded and 10289 or 10288
    local hunted = Shared.cycleQuest(questId, PRISTINE_SKULL, qty, nil,
        function()
            local q = bot.quest(questId)
            return Shared.huntMonster("lichwar", "Colossal Vordred",
                "Colossal Vordred's Skull", 15,
                { timeout = false, temp = true, quest = q })
        end)
    return hunted == true
end

local function nictosNecronomicon()
    if ownedAll(NICto) then return true end
    print(LABEL .. ": farming " .. NICto)
    if not engine.player.upgraded then
        print(LABEL .. ": " .. GRIM_FAVOR .. " and " .. NOXUS_FAVOR
            .. " are members-only drops, Nicto's Necronomicon "
            .. "cannot be farmed without membership")
        return false
    end
    if not farmFavor(10282, GRIM_FAVOR, "Grimskull War Medal", 5) then
        return false
    end
    if not farmFavor(10278, NOXUS_FAVOR, "Noxus War Medal", 5) then
        return false
    end
    if not farmPristineSkulls(66) then return false end
    local Voucher = require("lib.gold-voucher")
    local bought, buyErr = Voucher.buy("100k", 66)
    if not bought then
        print(LABEL .. ": buying Gold Voucher 100k x66 failed: "
            .. tostring(buyErr))
        return false
    end
    if not Shared.ensureBag(VOUCHER_100K, 66) then
        print(LABEL .. ": " .. VOUCHER_100K .. " x66 not in the bag")
        return false
    end
    local ok, err = Shared.buyAndWait(NICto_SHOP, NICto_MAP, NICto, 1)
    if not ok then
        print(LABEL .. ": buying " .. NICto .. " failed: " .. tostring(err))
        return false
    end
    if not ownedAll(NICto) then
        bot.drop.pickup({ NICto })
        Shared.waitFor(NICto, 1, { timeout = 10000 })
    end
    if not ownedAll(NICto) then
        print(LABEL .. ": " .. NICto .. " did not arrive after buying it")
        return false
    end
    return true
end

local function veratasNecronomicon()
    if ownedAll(VERATA) then return true end
    print(LABEL .. ": farming " .. VERATA)
    if not GrimskullTrolling.main(10) then
        print(LABEL .. ": Grimskull Trolling rank 10 not reached")
        return false
    end
    local called, bought, err = pcall(function()
        return bot.shop(2362, "gaolcell")
            :buyShopItemId(VERATA_SHOP_ITEM_ID, 1)
    end)
    if not called then
        print(LABEL .. ": shop 2362 failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print(LABEL .. ": " .. VERATA .. ": " .. tostring(err))
        return false
    end
    if not Shared.waitFor(VERATA, 1, { timeout = 10000 }) then
        print(LABEL .. ": " .. VERATA .. " did not arrive after buying it")
        return false
    end
    return true
end

function M.getLich(opts)
    opts = opts or {}
    opts.rankUp = opts.rankUp ~= false
    if ownedAll(CLASS) then
        print(LABEL .. ": already owned")
        if opts.rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
            return false, LABEL .. " owned but rank 10 not reached"
        end
        return true
    end
    local ok, err
    if not lichWarChain() then
        return false, LABEL .. " Lich War chain did not complete"
    end
    if not klaatuNecronomicon() then return false end
    if not nictosNecronomicon() then return false end
    if not veratasNecronomicon() then return false end
    for _, item in ipairs({ KLAATU, NICto, VERATA }) do
        if not Shared.ensureBag(item, 1) then
            return false, item .. " is not in the bag for quest 10339"
        end
    end
    bot.drop.add(CLASS_ITEM)
    ok, err = Class.runQuest(10339, {}, {
        skipCompleted = false,
        choice = CLASS_ITEM,
        register_rewards = true,
    })
    if not ok then return false, err end
    if not ownedAll(CLASS) then
        bot.drop.pickup({ CLASS })
        Shared.waitFor(CLASS, 1, { timeout = 10000 })
    end
    if not ownedAll(CLASS) then
        return false, LABEL .. " did not arrive after quest 10339"
    end
    print(LABEL .. ": acquired")
    if opts.rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
        return false, LABEL .. " acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getLich

function M.main()
    local ok, err = M.getLich({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        if not ownedAll(CLASS) then
            print(LABEL .. ": not acquired")
        end
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
