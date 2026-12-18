--- name: ArchFiend Class
--- keywords: archfiend, arch fiend, class, nation, nulgath, abyssal contract, void promotion, tercessuinotlim

-- ArchFiend class unlock, ported from Nation/Various/Archfiend.cs. Runs the
-- Abyssal Contract quest (8476, Void Promotion) for the contract, then buys
-- the class (item 18894) from shop 695 in tercessuinotlim. M.abyssalContract
-- is exported on its own, the way Skua's AbyssalContract() is reused by merge
-- scripts that only need the contract.
--
-- Reused instead of reimplemented: leveling to 50 (bots/farm/leveling),
-- Unidentified 13 (bots/farm/nation/unidentified-13), Totems (bots/farm/nation/
-- totem-of-nulgath), Void Auras (bots/farm/void-aura, Commanding when
-- Sepulchure's DoomKnight Armor is owned and Retrieve otherwise, matching the
-- Skua branch), and the Nation material chain below. Dark Crystal Shards,
-- Tainted Gems, Gems of Nulgath and Blood Gems of the Archfiend have no single
-- farm here, so they go bag first, then Swindle's Return Policy, then the
-- New Worlds pet quest when a pet is owned, then Supplies spinning, Skua's
-- FarmDarkCrystalShard/FarmTaintedGem/FarmGemofNulgath/FarmBloodGem order
-- minus Contract Exchange (quest 870, which needs Drudgen the Assistant and
-- spends an Unidentified 13 per turn-in).
--
-- Shop 1951 (Swindle's Ripoff Emporium) needs Contract With the Abyss (9541)
-- completed first, so the 9540/9541 pair is run inline when its chain slot
-- is short. The Pink and Gold Stars merge for Receipts of Swindle (x6 and
-- x16) and an Unmoulded Fiend Essence; receipts and the essence are sold in
-- the same shop (300k gold each and 15M gold), so shortfalls are bought
-- there instead of farmed.
--
-- Not ported, matching the other class ports: Skua's EquipClass(Solo) for
-- Dirtlicker (bring a solo-capable class; fights use the equipped class), its
-- gold farm (receipt and essence shortfalls stop the script when the gold
-- to buy them is not held), EquipClass choices and boosts elsewhere, and the
-- class rank-up.

local IS_MAIN = bot.isMain()

local M = {}

local CLASS = "ArchFiend"
local CLASS_ITEM = 18894
local CLASS_SHOP = 695
local CLASS_MAP = "tercessuinotlim"

local QUEST = 8476
local CONTRACT = "Abyssal Contract"
local LEVEL = 50

local UNI13 = "Unidentified 13"
local UNI13_QTY = 3
local PINK_STAR = "Pink Star Diamond of Nulgath"
local GOLD_STAR = "Gold Star of Avarice"
local BLACK_STAR = "Immortal Joe's Black Star"
local ABYSSAL_STAR = "Abyssal Star"
local BLOOD_STAR = "Blood Star of the Archfiend"
local DIRT_DROP = "Dirtlicker Demoted"

local DARK_CRYSTAL = "Dark Crystal Shard"
local DARK_CRYSTAL_QTY = 200
local TAINTED_GEM = "Tainted Gem"
local TAINTED_GEM_QTY = 300
local GEM_OF_NULGATH = "Gem of Nulgath"
local GEM_OF_NULGATH_QTY = 200
local BLOOD_GEM = "Blood Gem of the Archfiend"
local BLOOD_GEM_QTY = 20

local TOTEM_QTY = 8
local VOID_AURA = "Void Aura"
local VOID_AURA_QTY = 2
local DOOM_KNIGHT_ARMOR = 14474
local FAVOR = "Archfiend's Favor"
local FAVOR_QTY = 999

local TERCESS_SHOP = 1951
local ABYSSAL_SHOP = 456
local BLOOD_SHOP = 1206

local EMPORIUM_QUEST = 9540
local EMPORIUM_QUEST_DONE = 9541
local RECEIPT = "Receipt of Swindle"
local RECEIPT_PRICE = 300000
local ESSENCE = "Unmoulded Fiend Essence"
local ESSENCE_PRICE = 15000000

local Leveling = require("bots.farm.leveling")
local NWNO = require("bots.farm.nation.new-worlds-new-opportunities")
local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Uni13 = require("bots.farm.nation.unidentified-13")
local VoidAura = require("bots.farm.void-aura")

local DROPS = {
    CONTRACT, UNI13, PINK_STAR, BLACK_STAR, ABYSSAL_STAR, GOLD_STAR,
    BLOOD_STAR, DIRT_DROP, DARK_CRYSTAL, TAINTED_GEM, GEM_OF_NULGATH,
    BLOOD_GEM, "Totem of Nulgath", VOID_AURA, FAVOR, RECEIPT, ESSENCE,
}

local TURN_IN_ITEMS = {
    { item = UNI13, qty = UNI13_QTY },
    { item = PINK_STAR, qty = 1 },
    { item = BLACK_STAR, qty = 1 },
    { item = ABYSSAL_STAR, qty = 1 },
    { item = GOLD_STAR, qty = 1 },
    { item = BLOOD_STAR, qty = 1 },
    { item = DIRT_DROP, qty = 1 },
}

-- One shop buy for a quest item: pull it from the bank or unequip it first
-- when worn, since a turn-in refuses equipped or banked requirements.
local function buyQuestItem(plan)
    if bot.inventory.count(plan.item) >= 1 then return true end
    if bot.inventory.count(plan.item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(plan.item)
        if not ok then return false, err end
        local spent = 0
        while bot.inventory.count(plan.item, "equipped") > 0 and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        if bot.inventory.count(plan.item, "equipped") > 0 then
            return false, tostring(plan.item) .. " is still equipped"
        end
    end
    if Shared.ensureBag(plan.item, 1) then return true end
    local before = bot.inventory.count(plan.item)
    local called, bought, err = pcall(function()
        return bot.shop(plan.shop, plan.map):buy(plan.item, 1)
    end)
    if not called then
        return false, "shop " .. plan.shop .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(plan.item, before + 1, { timeout = 5000 }) then
        return false, tostring(plan.item) .. " did not arrive after buying it"
    end
    return true
end

local function buyIfMissing(shop, map, item)
    if bot.inventory.count(item) >= 1 then return true end
    local ok, err = buyQuestItem({ shop = shop, map = map, item = item })
    if not ok then
        return false, "could not buy " .. item .. ": " .. tostring(err)
    end
    return true
end

local function ensureGold(amount, purpose)
    local gold = engine.player.gold or 0
    if gold >= amount then return true end
    return false, "needs " .. amount .. " gold for " .. purpose .. ", holding "
        .. gold .. " (there is no gold farm here, so bring the gold first)"
end

-- Buys the shortfall of a gold-priced Emporium item; held receipts already
-- farmed through Swindle turn-ins count first, so gold is spent only on
-- what is missing.
local function buyEmporiumItem(item, qty, price)
    if Shared.ensureBag(item, qty) then return true end
    local shortfall = qty - bot.inventory.count(item)
    if shortfall < 1 then return true end
    local ok, err = ensureGold(shortfall * price, item)
    if not ok then return false, err end
    local before = bot.inventory.count(item)
    local called, bought, buyErr = pcall(function()
        return bot.shop(TERCESS_SHOP, "tercessuinotlim"):buy(item, shortfall)
    end)
    if not called then
        return false, "shop " .. TERCESS_SHOP .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(buyErr) end
    if not Shared.waitFor(item, before + shortfall, { timeout = 10000 }) then
        return false, tostring(item) .. " did not arrive after buying it"
    end
    return true
end

local function chainCompleted(q)
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return q.isCompleted() end
    return bot.questValue(data.slot) >= (data.value or 0)
end

-- Contract With the Abyss (9541) gates the Emporium: Beyond the Portal
-- (9540) first, against Death's Head in the citadel, then 9541 itself.
local function ensureEmporium()
    if chainCompleted(bot.quest(EMPORIUM_QUEST_DONE)) then return true end
    print("ArchFiend: unlocking Swindle's Ripoff Emporium (quests "
        .. EMPORIUM_QUEST .. "-" .. EMPORIUM_QUEST_DONE .. ")")
    local ok, err = Shared.completeQuest(EMPORIUM_QUEST, "citadel", {
        { item = "Death's Head Bested", qty = 1, monster = "Death's Head",
            cell = "m22", pad = "Left" },
    }, { wait_chain = true })
    if not ok then
        print("ArchFiend: quest " .. EMPORIUM_QUEST .. " failed: " .. tostring(err))
        return false
    end
    ok, err = Shared.completeQuest(EMPORIUM_QUEST_DONE, "tercessuinotlim", {},
        { wait_chain = true })
    if not ok then
        print("ArchFiend: quest " .. EMPORIUM_QUEST_DONE .. " failed: "
            .. tostring(err))
        return false
    end
    if not chainCompleted(bot.quest(EMPORIUM_QUEST_DONE)) then
        print("ArchFiend: Emporium did not unlock")
        return false
    end
    print("ArchFiend: Swindle's Ripoff Emporium unlocked")
    return true
end

-- Nation materials for the Abyssal Star and Blood Star shop costs. Swindle's
-- Return pays the chosen reward in bulk, so it goes first; the pet quest and
-- Supplies spinning are the fallbacks when it cannot run. Blood Gem is not a
-- Supplies (2857) reward, so it never falls back to that spin.
local function ensureMaterial(item, qty)
    if Shared.ensureBag(item, qty) then return true end
    print("ArchFiend: farming " .. qty .. " " .. item .. " (holding "
        .. bot.inventory.count(item) .. ")")
    local ok, err = Supplies.spinReturnFor(item, qty, "Escherion")
    if ok then return true end
    print("ArchFiend: Swindle's Return could not farm " .. item .. ": "
        .. tostring(err))
    if NWNO.petQuest() then
        ok, err = NWNO.farm(item, qty)
        if ok then return true end
        print("ArchFiend: New Worlds could not farm " .. item .. ": "
            .. tostring(err))
    end
    if item ~= BLOOD_GEM then
        ok, err = Supplies.spinFor(item, qty, "Escherion")
        if ok then return true end
    end
    return false, "could not farm " .. qty .. " " .. item .. ": " .. tostring(err)
end

local function ensureFavor()
    if Shared.ensureBag(FAVOR, FAVOR_QTY) then return true end
    bot.drop.add(FAVOR)
    print("ArchFiend: farming " .. FAVOR_QTY .. " " .. FAVOR .. " (holding "
        .. bot.inventory.count(FAVOR) .. ")")
    local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left", nil,
        FAVOR, FAVOR_QTY, { timeout = false })
    if not ok then
        return false, "Archfiend's Favor hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(FAVOR) < FAVOR_QTY then
        return false, "Archfiend's Favor did not reach " .. FAVOR_QTY
    end
    return true
end

local function ensureVoidAura()
    if Shared.ensureBag(VOID_AURA, VOID_AURA_QTY) then return true end
    local ok
    if bot.inventory.owns(DOOM_KNIGHT_ARMOR) then
        ok = VoidAura.commanding(VOID_AURA_QTY)
    else
        ok = VoidAura.retrieve(VOID_AURA_QTY)
    end
    if Shared.ensureBag(VOID_AURA, VOID_AURA_QTY) then return true end
    return ok == true, "Void Aura did not reach " .. VOID_AURA_QTY
end

local function acceptContractQuest()
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. QUEST .. " did not load: " .. tostring(why)
    end
    if q.isAccepted() then return q end
    local accepted, err = q.accept()
    if not accepted then
        return nil, "quest " .. QUEST .. " did not accept: " .. tostring(err)
    end
    return q
end

local function hunt(map, monster, item)
    -- Hunts never time out: this quest is accepted before its items are
    -- farmed, and a timed-out hunt would strand it mid-way.
    local ok, err = Shared.huntMonster(map, monster, item, 1, { timeout = false })
    if not ok then
        return false, item .. " hunt failed: " .. tostring(err)
    end
    return true
end

function M.abyssalContract()
    if Shared.ensureBag(CONTRACT, 1) then return true end

    bot.drop.add(DROPS)

    if not Leveling.farm(LEVEL) then
        print("ArchFiend: level " .. LEVEL .. " not reached")
        return false
    end

    local q, questErr = acceptContractQuest()
    if not q then
        print("ArchFiend: " .. tostring(questErr))
        return false
    end

    local uniOk, uniErr = Uni13.farmUni13(UNI13_QTY)
    if not uniOk then
        print("ArchFiend: Unidentified 13 farm failed: " .. tostring(uniErr))
        return false
    end

    local ok, err
    if bot.inventory.count(PINK_STAR) < 1 then
        if not ensureEmporium() then
            print("ArchFiend: not acquired")
            return false
        end
        ok, err = buyEmporiumItem(RECEIPT, 6, RECEIPT_PRICE)
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
    end
    ok, err = buyIfMissing(TERCESS_SHOP, "tercessuinotlim", PINK_STAR)
    if not ok then
        print("ArchFiend: " .. tostring(err))
        return false
    end

    ok, err = hunt("mercutio", "Mercutio", BLACK_STAR)
    if not ok then
        print("ArchFiend: " .. tostring(err))
        return false
    end

    if not Shared.ensureBag(ABYSSAL_STAR, 1) then
        ok, err = ensureMaterial(DARK_CRYSTAL, DARK_CRYSTAL_QTY)
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
        ok, err = ensureMaterial(TAINTED_GEM, TAINTED_GEM_QTY)
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
        ok, err = ensureMaterial(GEM_OF_NULGATH, GEM_OF_NULGATH_QTY)
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
        ok, err = buyIfMissing(ABYSSAL_SHOP, "evilwarnul", ABYSSAL_STAR)
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
    end

    if bot.inventory.count(GOLD_STAR) < 1 then
        if not ensureEmporium() then
            print("ArchFiend: not acquired")
            return false
        end
        ok, err = buyEmporiumItem(RECEIPT, 16, RECEIPT_PRICE)
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
        ok, err = buyEmporiumItem(ESSENCE, 1, ESSENCE_PRICE)
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
    end
    ok, err = buyIfMissing(TERCESS_SHOP, "tercessuinotlim", GOLD_STAR)
    if not ok then
        print("ArchFiend: " .. tostring(err))
        return false
    end

    if not Shared.ensureBag(BLOOD_STAR, 1) then
        ok, err = ensureMaterial(BLOOD_GEM, BLOOD_GEM_QTY)
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
        local totemOk, totemErr = Totem.farm(TOTEM_QTY)
        if not totemOk then
            print("ArchFiend: Totem of Nulgath farm failed: " .. tostring(totemErr))
            return false
        end
        ok, err = ensureVoidAura()
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
        ok, err = ensureFavor()
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
        ok, err = buyIfMissing(BLOOD_SHOP, "shadowblast", BLOOD_STAR)
        if not ok then
            print("ArchFiend: " .. tostring(err))
            return false
        end
    end

    ok, err = hunt("fiendshard", "Dirtlicker", DIRT_DROP)
    if not ok then
        print("ArchFiend: " .. tostring(err))
        return false
    end

    for _, need in ipairs(TURN_IN_ITEMS) do
        if not Shared.ensureBag(need.item, need.qty) then
            print("ArchFiend: only " .. bot.inventory.count(need.item) .. "/"
                .. need.qty .. " " .. need.item .. " in the bag for quest "
                .. QUEST)
            return false
        end
    end

    local turned, turnErr = Shared.turnIn(q,
        { choice = q.rewardChoice(), register_rewards = true })
    if not turned then
        print("ArchFiend: quest " .. QUEST .. " turn-in failed: "
            .. tostring(turnErr))
        return false
    end
    if not Shared.waitFor(CONTRACT, 1, { timeout = 10000 }) then
        print("ArchFiend: Abyssal Contract did not arrive after the turn-in")
        return false
    end
    return true
end

local function buyClass()
    local called, bought, err = pcall(function()
        return bot.shop(CLASS_SHOP, CLASS_MAP):buyId(CLASS_ITEM)
    end)
    if not called then
        print("ArchFiend: shop " .. CLASS_SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("ArchFiend: could not buy the class: " .. tostring(err))
        return false
    end
    local spent = 0
    while not bot.inventory.owns(CLASS_ITEM) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS_ITEM) then
        print("ArchFiend: the class did not arrive after buying it")
        return false
    end
    return true
end

function M.main()
    if bot.inventory.owns(CLASS_ITEM) then
        print("ArchFiend: already owned")
        return true
    end
    if not M.abyssalContract() then
        print("ArchFiend: not acquired")
        return false
    end
    if not buyClass() then
        print("ArchFiend: not acquired")
        return false
    end
    print("ArchFiend: acquired")
    return true
end

M.getArchfiend = M.main

if IS_MAIN then
    M.main()
end

return M
