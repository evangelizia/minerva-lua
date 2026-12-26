--- name: Unlock Forge Enchantments
--- keywords: forge enhancements, enhancement, unlock, forge weapon, forge cape, forge helm, lacerate, smite, praxis, hero's valiance, arcana's concerto, acheron, elysium, dauntless, ravenous, absolution, vainglory, avarice, penitence, lament, vim, examen, anima, pneuma, blacksmithing
--- select[Weapon Enhancement]: None, All, Forge Weapon Enhancement, Lacerate, Smite, Praxis, Hero's Valiance, Arcana's Concerto, Acheron, Elysium, Dauntless, Ravenous
--- select[Cape Enhancement]: None, All, Forge Cape Enhancement, Absolution, Vainglory, Avarice, Penitence, Lament
--- select[Helm Enhancement]: None, All, Forge Helm Enhancement, Vim, Examen, Anima, Pneuma
--- select[Sell quest class]: No, Yes
--- select[Use insignias for Arcana's Concerto]: Yes, No
--- select[Use insignias for Dauntless]: Yes, No

-- Unlock Forge Enchantments, ported from
-- Enhancement/UnlockForgeEnhancements.cs (ForgeUnlocks): the forge
-- quests that permanently unlock enhancement types at the forge.
-- Each method skips its quest when already completed, gates on
-- Experience (bots/farm/leveling) and Blacksmithing reputation
-- (bots/rep/blacksmithing), then farms the quest items.
--
-- Ported so far: the three base unlocks (Forge Weapon 8738, Forge
-- Cape 8758, Forge Helm 8828), Lacerate (8739), Smite (8740) and
-- the helm chain Vim (8824) / Examen (8825) / Anima (8826) /
-- Pneuma (8827): buy the base class at Classhalla, rank it to 10
-- (bots/farm/rank-up-class), then hunt Ethereal Essence in
-- towerofdoom10. The class is an accept requirement, so the Lua
-- order buys and ranks it before accepting (Skua accepts first).
-- Absolution (8743) and Vainglory (8744) follow: Slimed Sigils
-- and the Ascended pair from therift, then the five Awe relics
-- through bots/items/boosted/awe-gears (M.getPauldronRelic carries the
-- member shortcut Vainglory uses too).
-- Avarice (8745) farms Penance and Indulgence x50 through
-- bots/items/boosted/head-of-the-legion-beast after the Seven Circles
-- War story.
-- Penitence (8822) farms the Night Mare Scythe (quest 3270 off
-- Binky), Sapphire Orbs, the Boreal Cavalier Bardiche and Void
-- Scales off the ArchFiend DragonLord in underlair.
-- Lament (8823) closes the cape chain: Doom Heart off ULTRA
-- Sepulchure, Heart of the Sun through bots/story/third-spell
-- when missing, Flame Hearts, the Sloth chapter and its Hazmat
-- Suit, then Bloodless Hearts.
-- Praxis (9171) buys the Thief of Hours, Hashashin and Imperial
-- Chunin armors, hunts Dragon Rogue off Ektorax, farms 3 Yami
-- through Yami no Ronin (bots/class/yami-no-ronin), runs the
-- Yokai story, then earns Dragon Shinobi Tokens off the 1st
-- Head of Orochi (quest 7924 turn-ins on Perfect Orochi Scales)
-- for the DragonSoul Shinobi in shadowfortress.
-- Hero's Valiance (8741) closes the weapon chain: Fire Champion's
-- Armor (bots/items/boosted/fire-champions-armor), Dragon of Time without
-- extras, the Eternal Drakath set (bots/items/boosted/eternal-drakath-set),
-- one Lord of Order daily step, the Eternity Blade (quest 3485 off
-- Slugbutter), the DoomFire Token (Sepulchure's Original Helm's
-- ensureDoomFireToken) and ArchPaladin for the armor turn-in. The
-- 8741 turn-in only runs once Drakath the Eternal is owned.
-- Ravenous (9560) runs the Prime Fiend Shard storyline
-- (bots/story/nation/prime-fiend-shard, quests 9555-9559),
-- then buys the Gluttonous Maw at the Fiend Shard shop (2411)
-- for the turn-in. The Maw wants another 10 Roentgenium of
-- Nulgath behind the Elders' Blood daily gate, so a shortfall
-- stops with Skua's retry-tomorrow message.
-- Arcana's Concerto (8742) runs the Elegy of Madness saga,
-- farms the Prince Darkon's Poleaxe prerequisites and the
-- Darkon debris materials (bots/farm/materials/*), buys the
-- poleaxe (ultradrago 2066) and Darkon's Debris 2
-- (Reconstructed) (ultradarkon 2147), and stops at every
-- insignia gate with Skua's own messages: the King Drago and
-- Darkon ultra bosses cannot be killed by bots, so their
-- insignias must already be held. Every spend checks the
-- count first.
-- Acheron (8820) needs Dark Box + Dark Key owned before it
-- starts (monthly chest rares; the script logs a checklist
-- and stops without them), then Blacksmithing rank 8, the
-- Void Lodestone (??? off quest 5710, the Ebony Chest keys
-- 5723 with the house-shop Golden Key buy, Mercury Elixir
-- 5757, shop 1381), the Tyndarius chapter, The Power of
-- Darkness (shop 1380), 20 Dark Potion off 5710 turn-ins and
-- The Mortal Coil off Nulgath.
-- Elysium (8821) farms its four turn-ins before accepting
-- (Awescended is an accept-side requirement): 15 Bones from
-- the Void Realm (exported from necrotic-sword-of-doom), the
-- Blademaster Sword Scroll (exported from yami-no-ronin),
-- 3 Archfiend Essence Fragments (Nulgath Demands Work) and
-- the Awescended set (bots/items/boosted/awe-ascension). The Divine
-- Will off Azalith is not soloable -- Skua stops there asking
-- for a manual kill, and so does this port; rerunning resumes.
-- Dauntless (9172) closes the weapon chain: Shadows of War
-- core chapters, Malgor's Armor Set, ShadowFlame Blade prep
-- (Elemental Core x20 through mana-cradle's 9126 spec, then
-- the Dragon Blade off Titan Shadow Dragonlord) and Infernal
-- Flame Pyromancer prep (Tyndarius, Fire Avatar's Favor x75
-- through fire-avatar's taught 8244 farm), insignia buys at
-- ultraspeaker 2248 / fireavatar 2038 when enabled, and the
-- turn-in's Malgor Insignia x5 + Avatar Tyndarius Insignia
-- x10. Malgor Insignia cannot be farmed (Ultra Malgor);
-- Avatar insignia tops up through the 8245 daily farm.
-- The other enhancements are listed in the selects but not ported
-- yet; selecting one stops with a not-ported line. All weapon,
-- cape and helm enhancements are now ported.
--
-- Not ported, matching the other ports: Skua's Solo/Farm/Dodge
-- class swaps and GearStore saves (fights use the equipped class,
-- so bring a solo-capable class for the boss hunts), and the gold
-- Blacksmithing method (quest 8737 turn-ins paid with Gold
-- Voucher 500k; bots/rep/blacksmithing is the non-gold half).
-- Boss hunt items cross-checked against the wiki item pages
-- (tools/aqw-wiki): 1st Lord Of Chaos Helm off Escherion, Chaos
-- Dragonlord Helm off Vath in Stalagbite, Chaos Shogun Helmet off
-- Kitsune, Wolfwing Mask off Wolfwing.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local TowerOfDoom = require("bots.story.tower-of-doom")
local Leveling = require("bots.farm.leveling")
local BlacksmithingRep = require("bots.rep.blacksmithing")
local GoodRep = require("bots.rep.good")
local AweGears = require("bots.items.boosted.awe-gears")
local HeadOfTheLegionBeast = require("bots.items.boosted.head-of-the-legion-beast")
local RankUp = require("bots.farm.rank-up-class")
local EscherionChapter = require("bots.story.chaos-lords.01-escherion")
local KitsuneChapter = require("bots.story.chaos-lords.03-kitsune")
local ShadowfallRise = require("bots.story.sepulchure-saga.04-shadowfall-rise")
local SevenCirclesWar = require("bots.story.legion.seven-circles-war")
local ThirdSpell = require("bots.story.third-spell")
local SlothChapter = require("bots.story.seven-deadly-dragons.04-sloth")
local MysteriousEgg = require("bots.items.mysterious-egg")
local YamiNoRonin = require("bots.class.yami-no-ronin")
local YokaiStory = require("bots.story.yokai.00-yokai")
local DragonOfTime = require("bots.class.dragon-of-time")
local LordOfOrder = require("bots.class.lord-of-order")
local ArchPaladin = require("bots.class.archpaladin")
local FireChampionsArmor = require("bots.items.boosted.fire-champions-armor")
local EternalDrakath = require("bots.items.boosted.eternal-drakath-set")
local SepulchuresHelm = require("bots.items.sepulchures-original-helm")
local PrimeFiendShard = require("bots.story.nation.prime-fiend-shard")
local Tyndarius = require("bots.story.shadows-of-war.15-tyndarius")
local NecroticSwordOfDoom = require("bots.items.boosted.necrotic-sword-of-doom")
local AweAscension = require("bots.items.boosted.awe-ascension")
local NDW = require("bots.farm.nation.nulgath-demands-work")
local ShadowsOfWar = require("bots.story.shadows-of-war.00-shadows-of-war")
local MalgorsSet = require("bots.items.boosted.malgors-armor-set")
local ManaCradleMerge = require("bots.farm.merges.mana-cradle")
local FireAvatarMerge = require("bots.farm.merges.fire-avatar")
local ElegyOfMadness = require("bots.story.elegy-of-madness.00-elegy-of-madness")
local GoldFarm = require("bots.farm.gold-farm")
local AMelody = require("bots.farm.materials.a-melody")
local DarkonReceipt = require("bots.farm.materials.darkons-receipt")
local Teeth = require("bots.farm.materials.teeth")
local LasGratitude = require("bots.farm.materials.las-gratitude")
local AstravianMedal = require("bots.farm.materials.astravian-medal")
local UnfinishedScore = require("bots.farm.materials.unfinished-musical-score")
local BanditsCorrespondence = require("bots.farm.materials.bandits-correspondence")
local SukisPrestige = require("bots.farm.materials.sukis-prestige")
local AncientRemnant = require("bots.farm.materials.ancient-remnant")
local MourningFlower = require("bots.farm.materials.mourning-flower")
local Voucher = require("lib.gold-voucher")

local LABEL = "UnlockForgeEnchantments"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function unlocked(id)
    return bot.quest(id).isUnlocked()
end

local function experience(level)
    if (bot.player.level or 0) >= level then return true end
    print(LABEL .. ": farming experience to level " .. level)
    return Leveling.farm(level)
end

local function blacksmithing(rank)
    print(LABEL .. ": farming Blacksmithing reputation to rank " .. rank)
    if not BlacksmithingRep.main(rank) then
        print(LABEL .. ": Blacksmithing rank " .. rank .. " not reached")
        return false
    end
    return true
end

local function goodRep(rank)
    print(LABEL .. ": farming Good reputation to rank " .. rank)
    if not GoodRep.main(rank) then
        print(LABEL .. ": Good rank " .. rank .. " not reached")
        return false
    end
    return true
end

-- Forge quests are not story chains, so the run does not wait on
-- their chain slots; completedBefore guards reruns instead.
local function runQuest(id, steps, opts)
    opts = opts or {}
    if opts.waitChain == nil then opts.waitChain = false end
    if opts.register_rewards == nil then opts.register_rewards = true end
    local ok, err = Class.runQuest(id, steps, opts)
    if not ok then
        print(LABEL .. ": quest " .. id .. " failed: " .. tostring(err))
    end
    return ok
end

local function ensureTower(floor)
    local ok, err = TowerOfDoom.towerProgress(floor)
    if not ok then
        print(LABEL .. ": Tower of Doom floor " .. tostring(floor)
            .. " failed: " .. tostring(err))
    end
    return ok
end

local function huntTowerEssence(id, qty)
    if not ensureTower(10) then return false end
    return runQuest(id, {
        { map = "towerofdoom10", cell = "r8", pad = "Left",
          item = "Ethereal Essence", qty = qty },
    })
end

local function buyItem(shopId, map, item, quant)
    Shared.withdrawBank(item)
    local have = bot.inventory.count(item) + bot.inventory.count(item, "house")
    if have >= quant then return true end
    local missing = quant - have
    -- Merge rows can demand Gold Vouchers as turn-ins (Power Tonic
    -- wants 500k vouchers); buy those with held gold first, the way
    -- Skua's voucher farm does, instead of failing the merge short.
    -- A buy the server refuses still answers true here (the packet
    -- went out), so arrival is proven by ownership anywhere, with
    -- one retry, and the counts are logged when it never lands.
    local shop = bot.shop(shopId, map)
    local opened, row = pcall(function()
        shop:open()
        return shop:row(item)
    end)
    local function ensureVoucherTurnins()
        if not (opened and row and row.turnin) then return true end
        local stack = row.qty and row.qty > 0 and row.qty or 1
        local merges = math.ceil(missing / stack)
        for _, need in ipairs(row.turnin) do
            local needName = engine.inventory.nameOf(need.item_id)
            local size = needName and needName:match("^Gold Voucher (.+)$")
            if size then
                local want = need.qty * merges
                local ok, err = Voucher.buy(size, want)
                if not ok then return false, err end
                local bagged, bagErr = Shared.ensureBag(needName, want)
                if not bagged then return false, bagErr end
            end
        end
        return true
    end
    local function counts(name)
        return "bag " .. bot.inventory.count(name)
            .. ", bank " .. bot.inventory.count(name, "bank")
            .. ", house " .. bot.inventory.count(name, "house")
    end
    for attempt = 1, 2 do
        local vouched, voucherErr = ensureVoucherTurnins()
        if not vouched then return false, voucherErr end
        local before = bot.inventory.count(item)
        local called, bought, err = pcall(function()
            return bot.shop(shopId, map):buy(item, missing)
        end)
        if not called then
            return false, item .. ": shop " .. shopId .. " failed: " .. tostring(bought)
        end
        if not bought then
            return false, item .. ": " .. tostring(err)
        end
        if Shared.waitFor(item, before + missing, { timeout = 10000 }) then
            return true
        end
        bot.drop.pickup({ item })
        if Shared.ensureBag(item, before + missing) then return true end
        if attempt < 2 then
            print("buyItem: " .. item .. " attempt " .. attempt
                .. " did not arrive (" .. counts(item) .. "); retrying")
        end
    end
    return false, item .. " did not arrive after buying it (" .. counts(item) .. ")"
end

local function currentClass()
    return Class.wornClassName() or bot.player.class
end

local function restoreClass(previousClass)
    if previousClass == nil or previousClass == "" then return true end
    local ok, err = Class.equipClass(previousClass)
    if not ok then
        return false, "could not switch back to " .. tostring(previousClass)
            .. ": " .. tostring(err)
    end
    return true
end

-- Skua's optional SellQuestClass: put the class worn before the
-- buy back on, then sell the quest class at its Classhalla shop.
-- A failed sell only warns (Skua ignores the result too).
local function sellQuestClass(shopId, className, previousClass)
    local value = MINERVA.inputs["Sell quest class"]
    if value ~= "Yes" then return end
    if tostring(currentClass() or ""):lower() == className:lower()
        and previousClass ~= nil and previousClass ~= ""
        and bot.inventory.owns(previousClass) then
        local restored, restoreErr = restoreClass(previousClass)
        if not restored then
            print(LABEL .. ": " .. tostring(restoreErr))
        end
    end
    bot.shop(shopId, "classhalla"):open()
    local ok, err = bot.inventory.sell(className, 1)
    if not ok then
        print(LABEL .. ": could not sell " .. className .. ": " .. tostring(err))
    end
end

-- Buy a base class at Classhalla and rank it to 10, as Skua does
-- around the Vim-line quests. Their definitions only require
-- OWNING the class to accept (the Rogue/Healer/Warrior/Mage row
-- at qty 0, no class-point requirement), and Skua turns in
-- wearing its farm class, so rank 10 worn is not the gate; the
-- rank-up stays because an unworn class-point check at turn-in
-- cannot be ruled out from the quest data alone. A class item's
-- stack quantity is its class points, so an already-rank-10 class
-- is skipped without equipping it; a needed rank-up swaps back to
-- the previous class before returning, so the essence hunt fights
-- with it instead of the quest class. Returns true, or false and
-- why.
local function buyAndRankQuestClass(shopId, className, previousClass)
    local bought, buyErr = buyItem(shopId, "classhalla", className, 1)
    if not bought then return false, buyErr end
    if Class.isRank10(className) then
        print(LABEL .. ": " .. className .. " already rank 10")
        return true
    end
    local ranked = RankUp.rankUpClass(className, { label = LABEL })
    local restored, restoreErr = restoreClass(previousClass)
    if not ranked then
        return false, className .. " rank 10 not reached"
    end
    if not restored then return false, restoreErr end
    return true
end

-- Escherion is invulnerable while the Staff of Inversion stands;
-- the shared boss rules handle the staff (as the Escherion
-- chapter does), then the helm drops hunt like any boss drop.
local function huntEscherion(item, qty)
    bot.combat.rules("Escherion", "rules.escherion")
    return Shared.huntInCell("escherion", "Boss", "Left", "Escherion",
        item, qty or 1, { timeout = false })
end

local function huntKitsune(item, qty)
    bot.combat.rules("Kitsune", "rules.kitsune")
    return Shared.huntInCell("kitsune", "Boss", "Left", "Kitsune",
        item, qty or 1, { timeout = false })
end

-- Vath and the Stalagbite stand in the r2 boss cell (CoreBots.KillVath
-- jumps there): kill the Stalagbite when it stands, otherwise Vath,
-- until the helm lands. Joining the map alone lands in Enter, where
-- neither boss can be targeted.
local function huntVath(item)
    if bot.inventory.owns(item) then return true end
    bot.drop.add(item)
    while not bot.inventory.owns(item) do
        if bot.cell() ~= "r2" then
            local arrived = bot.travel("stalagbite", "r2", "Left")
            if arrived == false then
                bot.checkpoint(nil)
                return false, "could not join stalagbite r2"
            end
            bot.checkpoint()
        end
        if bot.monster("Stalagbite") then
            bot.kill("Stalagbite", { timeout = 120000 })
        elseif bot.monster("Vath") then
            bot.kill("Vath", { timeout = 120000 })
            bot.drop.pickup({ item })
        else
            bot.wait(250)
        end
    end
    bot.checkpoint(nil)
    return true
end

local function wolfwingItem(item)
    return Shared.huntMonster("wolfwing", "Wolfwing", item, 1,
        { timeout = false })
end

function M.forgeWeaponEnhancement()
    if completedBefore(8738) then
        print(LABEL .. ": Forge (Weapon) already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Forge (Weapon)")
    if not experience(30) then return false end
    EscherionChapter.main()
    if not blacksmithing(4) then return false end
    local ok = runQuest(8738, {
        { run = function() return huntEscherion("1st Lord Of Chaos Helm") end },
        { run = function() return huntVath("Chaos Dragonlord Helm") end },
        { run = function() return huntKitsune("Chaos Shogun Helmet") end },
        { run = function() return wolfwingItem("Wolfwing Mask") end },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Forge (Weapon)") end
    return ok
end

function M.forgeCapeEnhancement()
    if completedBefore(8758) then
        print(LABEL .. ": Forge (Cape) already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Forge (Cape)")
    if not experience(30) then return false end
    KitsuneChapter.main()
    if not blacksmithing(4) then return false end
    local ok = runQuest(8758, {
        { map = "lostruinswar", cell = "r7", pad = "Left",
          monster = "Diabolical Warlord", item = "Prismatic Celestial Wings", qty = 1 },
        { map = "lostruins", monster = "Infernal Warlord",
          item = "Broken Wings", qty = 1 },
        { map = "infernalspire", monster = "Azkorath",
          item = "Shadow's Wings", qty = 1 },
        { map = "infernalspire", monster = "Malxas",
          item = "Wings Of Destruction", qty = 1 },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Forge (Cape)") end
    return ok
end

function M.forgeHelmEnhancement()
    if completedBefore(8828) then
        print(LABEL .. ": Forge (Helm) already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Forge (Helm)")
    if not experience(30) then return false end
    if not blacksmithing(4) then return false end
    local ok = runQuest(8828, {
        { run = function() return huntEscherion("1st Lord Of Chaos Staff") end },
        { run = function() return huntVath("Chaos Dragonlord Axe") end },
        { run = function() return huntKitsune("Hanzamune Dragon Koi Blade") end },
        { run = function() return wolfwingItem("Wrath of the Werepyre") end },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Forge (Helm)") end
    return ok
end

-- The Greenguard chain (90-92) that unlocks Lacerate, only while
-- 8739 is still locked, as Skua gates it.
local function lacerateChain()
    if unlocked(8739) then return true end
    if not unlocked(92) then
        if not unlocked(91) then
            if not runQuest(90, {
                { map = "pirates", monster = "Shark Bait",
                  item = "Pirate Medallion", qty = 12 },
            }) then return false end
            if not runQuest(91, {
                { map = "greenguardwest", cell = "West1", pad = "Left",
                  monster = "Kittarian", item = "Kittarian's Wallet", qty = 2 },
                { map = "greenguardwest", cell = "West9", pad = "Left",
                  monster = "River Fishman", item = "River Fishman's Wallet", qty = 2 },
                { map = "greenguardwest", cell = "West10", pad = "Left",
                  monster = "Slime", item = "Slime-Soaked Wallet", qty = 2 },
                { map = "greenguardwest", cell = "West3", pad = "Left",
                  monster = "Frogzard", item = "Frogzard's Lint Hoard", qty = 2 },
                { map = "greenguardwest", cell = "West12", pad = "Up",
                  monster = "Big Bad Boar", item = "Big Bad Boar's Wallet", qty = 1 },
            }) then return false end
        end
    end
    if not completedBefore(92) then
        if not runQuest(92, {
            { map = "greenguardwest", monster = "Breken the Vile",
              item = "Breken the Vile's Sword", qty = 1 },
            { map = "greenguardwest", monster = "Ogug Stoneaxe",
              item = "Ogug Stoneaxe's Helmet", qty = 1 },
        }) then return false end
    end
    return true
end

local function ensureQuestItem(questId, steps, item)
    if bot.inventory.owns(item) then return true end
    return runQuest(questId, steps)
end

function M.lacerate()
    if completedBefore(8739) then
        print(LABEL .. ": Lacerate already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Lacerate")
    if not lacerateChain() then return false end
    if not experience(40) then return false end
    if not blacksmithing(5) then return false end
    local ok = runQuest(8739, {
        { map = "graveyard", monster = "Big Jack Sprat",
          item = "Undead Plague Spear", qty = 1 },
        { map = "river", monster = "Kuro", item = "Kuro's Wrath", qty = 1 },
        { run = function()
            return ensureQuestItem(279, {
                { map = "warhorc", monster = "Horc Master",
                  item = "Boss Prize", qty = 1 },
            }, "Massive Horc Cleaver")
        end },
        { run = function()
            return ensureQuestItem(316, {
                { map = "greenguardeast", collect = {
                    { send = 54, item = "Juggling Swords", qty = 7 },
                } },
                { map = "greenguardeast", monster = "Spider",
                  item = "Tiny Sword", qty = 1 },
            }, "Sword in the Stone")
        end },
        { run = function()
            return ensureQuestItem(301, {
                { map = "farm", collect = {
                    { send = 55, item = "Milk Bottle", qty = 4 },
                } },
                { map = "farm", monster = "Mosquito",
                  item = "Mosquito Juice", qty = 1 },
            }, "Forest Axe")
        end },
        -- Black Knight Orb (CoreFarms.BlackKnightOrb), quest 318.
        { run = function()
            return ensureQuestItem(318, {
                { map = "well", monster = "Gell Oh No",
                  item = "Black Knight Leg Piece", qty = 1 },
                { map = "greendragon", monster = "Greenguard Dragon",
                  item = "Black Knight Chest Piece", qty = 1 },
                { map = "deathgazer", monster = "Deathgazer",
                  item = "Black Knight Shoulder Piece", qty = 1 },
                { map = "trunk", monster = "GreenGuard Basilisk",
                  item = "Black Knight Arm Piece", qty = 1 },
            }, "Black Knight Orb")
        end },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Lacerate") end
    return ok
end

function M.smite()
    if completedBefore(8740) then
        print(LABEL .. ": Smite already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Smite")
    if not experience(60) then return false end
    if not blacksmithing(6) then return false end
    ShadowfallRise.main()
    local ok = runQuest(8740, {
        { map = "shadowattack", monster = "Death",
          item = "Death's Power", qty = 3 },
        { run = function() return huntEscherion("Chaotic Power", 7) end },
        { map = "shadowrealmpast", monster = "Pure Shadowscythe",
          item = "Empowered Essence", qty = 50 },
        { map = "undergroundlabb", monster = "Ultra Battle Gem",
          item = "Gem Power", qty = 25 },
        { run = function() return buyItem(2116, "alchemyacademy", "Power Tonic", 10) end },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Smite") end
    return ok
end

-- Dragon Shinobi Tokens are quest 7924's turn-in reward (10
-- Perfect Orochi Scales off the 1st Head of Orochi in
-- shadowfortress r12), one token per turn-in, as Skua's
-- registered-quest hunt loops them.
local function ensureDragonShinobiTokens(quant)
    local function tokenCount()
        return bot.inventory.count("Dragon Shinobi Token")
            + bot.inventory.count("Dragon Shinobi Token", "bank")
    end
    local stalls = 0
    while tokenCount() < quant do
        local before = tokenCount()
        -- Repeatable: its slot (278) stays at the quest value after
        -- the first turn-in, so the default skip-completed would
        -- short-circuit every later cycle without granting tokens.
        local ok, err = runQuest(7924, {
            { map = "shadowfortress", cell = "r12", pad = "Top",
              item = "Perfect Orochi Scales", qty = 10 },
        }, { skipCompleted = false })
        if not ok then return false, err end
        if tokenCount() > before then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                return false, "Dragon Shinobi Token did not reach " .. quant
                    .. " (stopping at " .. tokenCount() .. ")"
            end
        end
    end
    return true
end

function M.praxis()
    if completedBefore(9171) then
        print(LABEL .. ": Praxis already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Praxis")
    if not experience(60) then return false end
    if not blacksmithing(6) then return false end
    local called, result, callErr = pcall(YokaiStory.main)
    if not called then
        print(LABEL .. ": Yokai story: " .. tostring(result))
        return false
    end
    if result == false then
        print(LABEL .. ": Yokai story: " .. tostring(callErr))
        return false
    end
    local ok = runQuest(9171, {
        { run = function()
            return buyItem(439, "thespan", "Thief of Hours Armor", 1)
        end },
        { run = function()
            return buyItem(69, "yulgar", "Hashashin Armor", 1)
        end },
        { run = function()
            return buyItem(95, "dragonkoiz", "Imperial Chunin Clone", 1)
        end },
        { map = "ectocave", monster = "Ektorax",
          item = "Dragon Rogue", qty = 1 },
        { run = function() return YamiNoRonin.ensureYami(3) end },
        { run = function() return ensureDragonShinobiTokens(100) end },
        { run = function()
            return buyItem(1968, "shadowfortress", "DragonSoul Shinobi", 1)
        end },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Praxis") end
    return ok
end

function M.herosValiance()
    if completedBefore(8741) then
        print(LABEL .. ": Hero's Valiance already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Hero's Valiance")
    if not experience(100) then return false end
    if not blacksmithing(10) then return false end

    local ok, err = FireChampionsArmor.getFireChampionsArmor()
    if not ok then
        print(LABEL .. ": Fire Champion's Armor failed: " .. tostring(err))
        return false
    end
    ok, err = DragonOfTime.getDoT({ doExtra = false })
    if not ok then
        print(LABEL .. ": Dragon of Time failed: " .. tostring(err))
        return false
    end

    local eternalOk = EternalDrakath.getDrakathTheEternal()
    if not eternalOk then
        print(LABEL .. ": Hero's Valiance cannot finish without Drakath the Eternal. "
            .. "Continuing with the remaining materials. Check the earlier "
            .. "Drakath prerequisite messages.")
        print(LABEL .. ": \"Drakath Armor\": x"
            .. bot.inventory.count("Drakath Armor")
            .. ", \"Dage's Scroll Fragment\" x"
            .. bot.inventory.count("Dage's Scroll Fragment")
            .. ", \"Drakath the Eternal\" x"
            .. bot.inventory.count("Drakath the Eternal"))
    end

    -- One daily step; a refusal just means today is already done,
    -- and the 7165 gate below decides the armor buy either way.
    LordOfOrder.getLoO()

    if not bot.inventory.owns(23689) then
        Shared.withdrawBank(23689)
    end
    if not bot.inventory.owns(23689) then
        if not ensureTower(10) then return false end
        if not runQuest(3485, {
            { map = "towerofdoom10", monster = "Slugbutter",
                item = 23677, qty = 1 },
        }) then
            return false
        end
    end

    local q, acceptErr = Shared.acceptQuest(8741, { skip_once = true })
    if not q then
        if acceptErr then
            print(LABEL .. ": quest 8741 did not accept: " .. tostring(acceptErr))
            return false
        end
        print(LABEL .. ": Enhancement Unlocked: Hero's Valiance")
        return true
    end

    ok, err = SepulchuresHelm.ensureDoomFireToken()
    if not ok then
        print(LABEL .. ": Gravelyn's DoomFire Token failed: "
            .. tostring(err))
        return false
    end
    if not ArchPaladin.main() then
        print(LABEL .. ": ArchPaladin acquire failed")
        return false
    end
    if not completedBefore(7165) then
        print(LABEL .. ": Lord of Order final quest 7165 is not complete; "
            .. "ArchPaladin Armor buy skipped (the daily chain advances tomorrow)")
        return false
    end
    ok, err = buyItem(1303, "darkthronehub", "ArchPaladin Armor", 1)
    if not ok then
        print(LABEL .. ": ArchPaladin Armor buy failed: " .. tostring(err))
        return false
    end

    if eternalOk and bot.inventory.owns("Drakath the Eternal") then
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            print(LABEL .. ": quest 8741 turn-in failed: " .. tostring(turnErr))
            return false
        end
        print(LABEL .. ": Enhancement Unlocked: Hero's Valiance")
        return true
    end
    print(LABEL .. ": Hero's Valiance was not completed because Drakath the Eternal "
        .. "is missing. Check the earlier Drakath prerequisite messages before "
        .. "farming more daily fragments.")
    return false
end

function M.ravenous()
    if completedBefore(9560) then
        print(LABEL .. ": Ravenous already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Ravenous")
    if not experience(100) then return false end
    if not PrimeFiendShard.storyline() then return false end
    if not bot.inventory.owns("Gluttonous Maw") then
        local bought = Shared.buyAndWait(2411, bot.player.map,
            "Gluttonous Maw")
        if not bought or not bot.inventory.owns("Gluttonous Maw") then
            print(LABEL .. ": Cannot complete Ravenous: requires"
                .. " Gluttonous Maw, which needs 10 Roentgeniums"
                .. " of Nulgath (daily). Try again tomorrow.")
            return false
        end
    end
    local ok, err = Class.runQuest(9560, {})
    if not ok then
        print(LABEL .. ": quest 9560 turn-in failed: " .. tostring(err))
        return false
    end
    print(LABEL .. ": Enhancement Unlocked: Ravenous")
    return true
end

local function useInsignias()
    local value = MINERVA.inputs["Use insignias for Arcana's Concerto"]
    return value ~= "No"
end

local function insigniaHeld(name, quant)
    Shared.withdrawBank(name)
    return bot.inventory.count(name) >= quant
end

local function matFarm(module, item, quant)
    if bot.inventory.count(item) >= quant then return true end
    print(LABEL .. ": farming " .. item .. " to " .. quant)
    local ok, err = module.farm(quant)
    if not ok then return false, err end
    return bot.inventory.count(item) >= quant
end

local function ensurePoleaxe(useInsig)
    local poleaxe = "Prince Darkon's Poleaxe"
    if bot.inventory.owns(poleaxe) then
        return Shared.ensureBag(poleaxe, 1)
    end
    local mats = {
        { AMelody, "A Melody" }, { DarkonReceipt, "Darkon's Receipt" },
        { Teeth, "Teeth" }, { LasGratitude, "La's Gratitude" },
        { AstravianMedal, "Astravian Medal" },
    }
    for _, mat in ipairs(mats) do
        local ok, err = matFarm(mat[1], mat[2], 22)
        if not ok then return false, err end
    end
    if bot.inventory.count("Darkon's Instant Noodle") < 22 then
        if not GoldFarm.farm(48888884) then
            return false, "gold did not reach 48888884 for Darkon's Instant Noodle"
        end
        local ok, err = Shared.buyAndWait(1831, "garden",
            "Darkon's Instant Noodle",
            22 - bot.inventory.count("Darkon's Instant Noodle"))
        if not ok then
            return false, "Darkon's Instant Noodle buy failed: "
                .. tostring(err)
        end
    end
    if not useInsig then return true end
    if not bot.inventory.owns("Algie's Bow")
        and insigniaHeld("King Drago Insignia", 5) then
        local ok, err = Shared.buyAndWait(2066, "ultradrago", "Algie's Bow")
        if not ok then
            return false, "Algie's Bow buy failed: " .. tostring(err)
        end
    end
    if not bot.inventory.owns("Dene's Axe")
        and insigniaHeld("King Drago Insignia", 5) then
        local ok, err = Shared.buyAndWait(2066, "ultradrago", "Dene's Axe")
        if not ok then
            return false, "Dene's Axe buy failed: " .. tostring(err)
        end
    end
    if insigniaHeld("King Drago Insignia", 10) then
        local ok, err = Shared.buyAndWait(2066, "ultradrago", poleaxe)
        if not ok then
            return false, poleaxe .. " buy failed: " .. tostring(err)
        end
    end
    return bot.inventory.owns(poleaxe)
end

local function ensureDebrisReconstructed(useInsig)
    local recovered = "Darkon's Debris 2 (Recovered)"
    local reconstructed = "Darkon's Debris 2 (Reconstructed)"
    if bot.inventory.owns(reconstructed) then
        return Shared.ensureBag(reconstructed, 1)
    end
    if not bot.inventory.owns(recovered) then
        local ok, err = matFarm(UnfinishedScore, "Unfinished Musical Score", 22)
        if not ok then return false, err end
        if (tonumber(engine.player.gold) or 0) < 50000 then
            if not GoldFarm.farm(50000) then
                return false, "gold did not reach 50000 for Gold Voucher 25k"
            end
        end
        if bot.inventory.count("Gold Voucher 25k") < 2 then
            local bought, buyErr = Shared.buyAndWait(2141, "theworld",
                "Gold Voucher 25k", 2 - bot.inventory.count("Gold Voucher 25k"))
            if not bought then
                return false, "Gold Voucher 25k buy failed: "
                    .. tostring(buyErr)
            end
        end
        local bought, buyErr = Shared.buyAndWait(2141, "theworld", recovered)
        if not bought then
            return false, recovered .. " buy failed: " .. tostring(buyErr)
        end
        if not bot.inventory.owns(recovered) then
            print(LABEL .. ": \"Darkon's Debris 2 (Recovered)\" could not be"
                .. " purchased. Stopping before farming the remaining materials.")
            return false
        end
    end
    local mats = {
        { BanditsCorrespondence, "Bandit's Correspondence" },
        { SukisPrestige, "Suki's Prestige" },
        { AncientRemnant, "Ancient Remnant" },
    }
    for _, mat in ipairs(mats) do
        local ok, err = matFarm(mat[1], mat[2], 22)
        if not ok then return false, err end
    end
    local ok, err = MourningFlower.farm(22, 0)
    if not ok then return false, err end
    if not useInsig then
        print(LABEL .. ": \"UseInsignOnArcanasConcerto\" is set to false."
            .. " Please buy \"Darkon's Debris 2 (Reconstructed)\" from the"
            .. " shop manually, then complete QuestID 8742 yourself.")
        return false
    end
    if not insigniaHeld("Darkon Insignia", 20) then
        print(LABEL .. ": x20 \"Darkon Insignia\" is required to continue"
            .. " the quest. Our bots cannot *currently* kill this mob;"
            .. " use Grim (different client) & @InsertNameHere's ultra bot.")
        return false
    end
    local bought, buyErr = Shared.buyAndWait(2147, "ultradarkon", reconstructed)
    if not bought then
        return false, reconstructed .. " buy failed: " .. tostring(buyErr)
    end
    return Shared.ensureBag(reconstructed, 1)
end

function M.arcanaConcerto()
    if completedBefore(8742) then
        print(LABEL .. ": Arcana's Concerto already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Arcana's Concerto")
    local called, result = pcall(function() return ElegyOfMadness.main() end)
    if not called then
        print(LABEL .. ": Elegy of Madness story failed: " .. tostring(result))
        return false
    end
    if result == false then
        print(LABEL .. ": Elegy of Madness story did not complete")
        return false
    end
    if not experience(100) then return false end
    if not blacksmithing(10) then return false end
    if not completedBefore(8746) then
        print(LABEL .. ": You must have faced Darkon the Conductor and done"
            .. " the weekly quest in order to unlock \"Arcana's Concerto\".")
        return false
    end

    local useInsig = useInsignias()
    local ok, err = ensurePoleaxe(useInsig)
    if not ok then
        if err then print(LABEL .. ": " .. tostring(err)) end
        return false
    end
    if not bot.inventory.owns("Prince Darkon's Poleaxe") then
        print(LABEL .. ": \"Prince Darkon's Poleaxe\" is required to"
            .. " continue the Arcana's Concerto unlock. Farm/merge it"
            .. " at /ultradrago.")
        return false
    end

    ok, err = ensureDebrisReconstructed(useInsig)
    if not ok then
        if err then print(LABEL .. ": " .. tostring(err)) end
        return false
    end

    if not insigniaHeld("King Drago Insignia", 5) then
        print(LABEL .. ": x5 \"King Drago Insignia\" is required to"
            .. " continue the quest. Our bots cannot *currently* kill"
            .. " this mob; use Grim (different client) &"
            .. " @InsertNameHere's ultra bot.")
        return false
    end
    if not insigniaHeld("Darkon Insignia", 5) then
        print(LABEL .. ": x5 \"Darkon Insignia\" is required to continue"
            .. " the quest. Our bots cannot *currently* kill this mob;"
            .. " use Grim (different client) & @InsertNameHere's ultra bot.")
        return false
    end
    if not bot.inventory.owns("Prince Darkon's Poleaxe")
        or not bot.inventory.owns("Darkon's Debris 2 (Reconstructed)") then
        print(LABEL .. ": Arcana's Concerto requirements are not complete."
            .. " \"Prince Darkon's Poleaxe\" and \"Darkon's Debris 2"
            .. " (Reconstructed)\" are both required.")
        return false
    end

    local ensured = Shared.ensureBag("Prince Darkon's Poleaxe", 1)
        and Shared.ensureBag("Darkon's Debris 2 (Reconstructed)", 1)
    if not ensured then
        print(LABEL .. ": poleaxe or reconstructed debris is not in the bag")
        return false
    end
    ok, err = Class.runQuest(8742, {})
    if not ok then
        print(LABEL .. ": quest 8742 turn-in failed: " .. tostring(err))
        return false
    end
    print(LABEL .. ": Enhancement Unlocked: Arcana's Concerto")
    return true
end

local DARK_BOX_ID = 38566
local DARK_KEY_ID = 38567
local QUESTION_MARK_ID = 38565

local function darkGemMap()
    return engine.player.upgraded and "ruins" or "darkfortress"
end

local function turnDarkBoxQuest()
    local q, err = Shared.acceptQuest(5710)
    if not q then
        return false, "quest 5710 did not accept: " .. tostring(err)
    end
    local ok, huntErr = Shared.huntMonster(darkGemMap(), "Dark Elemental",
        "Dark Gem", 1, { timeout = false, quest = q })
    if not ok then return false, huntErr end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = false })
    if not turned then
        return false, "quest 5710 turn-in failed: " .. tostring(turnErr)
    end
    return true
end

local function ensureQuestionMark()
    if bot.inventory.owns(QUESTION_MARK_ID) then return true end
    bot.drop.add(QUESTION_MARK_ID)
    bot.drop.add("Dark Potion")
    while not bot.inventory.owns(QUESTION_MARK_ID) do
        local ok, err = turnDarkBoxQuest()
        if not ok then return false, err end
        if not bot.inventory.owns(QUESTION_MARK_ID) then
            Shared.waitFor(QUESTION_MARK_ID, 1, { timeout = 5000 })
        end
    end
    return true
end

local function buyGoldenKey()
    if bot.inventory.count("Golden Key") >= 1 then return true end
    engine.send("house", 1, engine.player.name)
    bot.wait(5000)
    local called, bought, err = pcall(function()
        return bot.shop(336, bot.player.map):buy("Golden Key")
    end)
    if not called then
        return false, "Golden Key buy failed: " .. tostring(bought)
    end
    if not bought then
        return false, "Golden Key buy failed: " .. tostring(err)
    end
    local spent = 0
    while bot.inventory.count("Golden Key") < 1 and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    return bot.inventory.count("Golden Key") >= 1
end

local function ensureArcaneLodestone()
    if bot.inventory.owns("Arcane Lodestone") then
        return Shared.ensureBag("Arcane Lodestone", 1)
    end
    local ok, err = ensureQuestionMark()
    if not ok then return false, err end
    if not bot.inventory.owns(QUESTION_MARK_ID) then
        print(LABEL .. ": Cannot Accept Quest Without Item \"???\"")
        return false
    end
    ok, err = Class.runQuest(5723, {
        { map = "dreadfire", monster = "Stray Mana",
            item = "Bronze Key", qty = 1 },
        { map = "dreadfire", monster = "Living Brimstone",
            item = "Silver Key", qty = 1 },
        { run = buyGoldenKey },
    })
    if not ok then return false, err end
    return Shared.ensureBag("Arcane Lodestone", 1)
end

local function ensureVoidLodestone()
    if bot.inventory.owns("Void Lodestone") then
        return Shared.ensureBag("Void Lodestone", 1)
    end
    local ok, err = ensureArcaneLodestone()
    if not ok then return false, err end
    if not bot.inventory.owns("Mercury Elixir") then
        ok, err = Class.runQuest(5757, {
            { map = "battleunderb", monster = "The Lost",
                item = "Mercury Elixir", qty = 1 },
        })
        if not ok then return false, err end
        if not Shared.waitFor("Mercury Elixir", 1, { timeout = 10000 }) then
            return false, "Mercury Elixir did not arrive after quest 5757"
        end
    end
    local bought, buyErr = Shared.buyAndWait(1381, "doomwood", "Void Lodestone")
    if not bought then
        return false, "Void Lodestone buy failed: " .. tostring(buyErr)
    end
    return Shared.ensureBag("Void Lodestone", 1)
end

local function ensureDarkPotions(quant)
    bot.drop.add("Dark Potion")
    while bot.inventory.count("Dark Potion") < quant do
        local ok, err = turnDarkBoxQuest()
        if not ok then return false, err end
    end
    return true
end

function M.acheron()
    local hasBox = bot.inventory.owns(DARK_BOX_ID)
    local hasKey = bot.inventory.owns(DARK_KEY_ID)
    if completedBefore(8820) then
        print(LABEL .. ": Skipped: \"Acheron\" (8820) is already completed.")
        return true
    end
    if not hasBox or not hasKey then
        print(LABEL .. ": Skipped: Required items (Dark Box, Dark Key)"
            .. " are missing from inventory.")
        print(LABEL .. ": Dark Key: " .. (hasKey and "✔️" or "❌"))
        print(LABEL .. ": Dark Box: " .. (hasBox and "✔️" or "❌"))
        return false
    end
    print(LABEL .. ": unlocking Enhancement: Acheron")
    if not blacksmithing(8) then return false end

    local ok, err = ensureVoidLodestone()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    local called, result = pcall(function() return Tyndarius.main() end)
    if not called then
        print(LABEL .. ": Tyndarius story failed: " .. tostring(result))
        return false
    end
    if result == false then
        print(LABEL .. ": Tyndarius story did not complete")
        return false
    end

    if bot.inventory.count("The Power of Darkness") < 1 then
        local bought, buyErr = Shared.buyAndWait(1380, "doomwood",
            "The Power of Darkness")
        if not bought then
            print(LABEL .. ": The Power of Darkness buy failed: "
                .. tostring(buyErr))
            return false
        end
    end

    ok, err = ensureDarkPotions(20)
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    ok, err = Class.runQuest(8820, {
        { map = "tercessuinotlim", monster = "Nulgath",
            item = "The Mortal Coil", qty = 1 },
    })
    if not ok then
        print(LABEL .. ": quest 8820 turn-in failed: " .. tostring(err))
        return false
    end
    print(LABEL .. ": Enhancement Unlocked: Acheron")
    return true
end

function M.elysium()
    if completedBefore(8821) then
        print(LABEL .. ": Elysium already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Elysium")
    if not blacksmithing(10) then return false end

    local ok, err = NecroticSwordOfDoom.bonesVoidRealm(15)
    if not ok then
        print(LABEL .. ": Bones from the Void Realm: " .. tostring(err))
        return false
    end
    local ensured = Shared.ensureBag("Bones from the Void Realm", 15)
    if not ensured then
        print(LABEL .. ": Bones from the Void Realm is not in the bag")
        return false
    end

    ok, err = YamiNoRonin.ensureBlademasterScroll()
    if not ok then
        print(LABEL .. ": Blademaster Sword Scroll: " .. tostring(err))
        return false
    end

    ok, err = NDW.quest("Archfiend Essence Fragment", 3)
    if not ok then
        print(LABEL .. ": Archfiend Essence Fragment: " .. tostring(err))
        return false
    end

    ok, err = AweAscension.getAwescended()
    if not ok then
        print(LABEL .. ": Awescended: " .. tostring(err))
        return false
    end
    ensured = Shared.ensureBag("Awescended", 1)
    if not ensured then
        print(LABEL .. ": Awescended is not in the bag")
        return false
    end

    Shared.withdrawBank("The Divine Will")
    if bot.inventory.count("The Divine Will") < 1 then
        print(LABEL .. ": \"Azalith\" is not Soloable, please go kill it"
            .. " otherwise for the Drop \"The Divine Will\", and return"
            .. " here and re-run the script.")
        return false
    end

    ensured = Shared.ensureBag("Archfiend Essence Fragment", 3)
        and Shared.ensureBag("Blademaster Sword Scroll", 1)
        and Shared.ensureBag("The Divine Will", 1)
    if not ensured then
        print(LABEL .. ": an Elysium turn-in item is not in the bag")
        return false
    end

    ok, err = Class.runQuest(8821, {})
    if not ok then
        print(LABEL .. ": quest 8821 turn-in failed: " .. tostring(err))
        return false
    end
    print(LABEL .. ": Enhancement Unlocked: Elysium")
    return true
end

local DAUNTLESS_ITEMS = {
    "ShadowLord's Helm", "Malgor the ShadowLord",
    "Malgor's ShadowFlame Blade", "Infernal Flame Pyromancer",
}

local function useInsigniasDauntless()
    local value = MINERVA.inputs["Use insignias for Dauntless"]
    return value ~= "No"
end

local function dauntlessHeld()
    for _, name in ipairs(DAUNTLESS_ITEMS) do
        if bot.inventory.count(name) < 1 then return false end
    end
    return true
end

local function sagaCall(fn, label)
    local called, result = pcall(fn)
    if not called then
        return false, label .. " failed: " .. tostring(result)
    end
    if result == false then
        return false, label .. " did not complete"
    end
    return true
end

function M.dauntless()
    if completedBefore(9172) then
        print(LABEL .. ": Dauntless already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Dauntless")
    if not blacksmithing(10) then return false end
    print(LABEL .. ": The only items the bot can get are:"
        .. " \"Malgor the ShadowLord\" and \"ShadowLord's Helm\"")

    local malgorTotal, avatarTotal = 5, 10

    if not dauntlessHeld() then
        local ok, err = sagaCall(function()
            return ShadowsOfWar.through(14)
        end, "Shadows of War core story")
        if not ok then
            print(LABEL .. ": " .. tostring(err))
            return false
        end

        ok, err = MalgorsSet.getSet()
        if not ok then
            print(LABEL .. ": Malgor's Armor Set: " .. tostring(err))
            return false
        end

        if bot.inventory.count("Malgor's ShadowFlame Blade") < 1 then
            if not ManaCradleMerge.farmIngredient("Elemental Core", 20) then
                print(LABEL .. ": Elemental Core farm failed")
                return false
            end
            if bot.inventory.count("ShadowFlame Dragon Blade") < 1 then
                local hunted, huntErr = Shared.huntMonster("shadowgrove",
                    "Titan Shadow Dragonlord", "ShadowFlame Dragon Blade",
                    1, { timeout = false })
                if not hunted then
                    print(LABEL .. ": ShadowFlame Dragon Blade hunt failed: "
                        .. tostring(huntErr))
                    return false
                end
            end
        end

        if bot.inventory.count("Infernal Flame Pyromancer") < 1 then
            ok, err = sagaCall(function() return Tyndarius.main() end,
                "Tyndarius story")
            if not ok then
                print(LABEL .. ": " .. tostring(err))
                return false
            end
            if not FireAvatarMerge.farmIngredient("Fire Avatar's Favor", 75) then
                print(LABEL .. ": Fire Avatar's Favor farm failed")
                return false
            end
        end

        if useInsigniasDauntless() then
            Shared.withdrawBank("Malgor Insignia")
            Shared.withdrawBank("Avatar Tyndarius Insignia")
            if bot.inventory.count("Malgor's ShadowFlame Blade") < 1
                and bot.inventory.count("Malgor Insignia") >= 20 then
                local bought = Shared.buyAndWait(2248, "ultraspeaker",
                    "Malgor's ShadowFlame Blade")
                if not bought then malgorTotal = malgorTotal + 20 end
            else
                malgorTotal = malgorTotal + 20
            end
            if bot.inventory.count("Infernal Flame Pyromancer") < 1
                and bot.inventory.count("Avatar Tyndarius Insignia") >= 20 then
                local bought = Shared.buyAndWait(2038, "fireavatar",
                    "Infernal Flame Pyromancer")
                if not bought then avatarTotal = avatarTotal + 20 end
            else
                avatarTotal = avatarTotal + 20
            end
        end
    end

    Shared.withdrawBank("Avatar Tyndarius Insignia")
    if bot.inventory.count("Avatar Tyndarius Insignia") < 10 then
        FireAvatarMerge.farmInsignia(10)
    end
    Shared.withdrawBank("Malgor Insignia")
    Shared.withdrawBank("Avatar Tyndarius Insignia")
    for _, name in ipairs(DAUNTLESS_ITEMS) do
        Shared.ensureBag(name, 1)
    end

    if dauntlessHeld()
        and bot.inventory.count("Malgor Insignia") >= 5
        and bot.inventory.count("Avatar Tyndarius Insignia") >= 10 then
        local ok, err = Class.runQuest(9172, {})
        if not ok then
            print(LABEL .. ": quest 9172 turn-in failed: " .. tostring(err))
            return false
        end
        print(LABEL .. ": Enhancement Unlocked: Dauntless")
        return true
    end

    print(LABEL .. ": Items still needed(the bot cannot farm these):")
    for _, name in ipairs(DAUNTLESS_ITEMS) do
        if bot.inventory.count(name) < 1 then
            print(LABEL .. ": Missing \"" .. name .. "\" x1")
        end
    end
    print(LABEL .. ": Missing \"Malgor Insignia\" x " .. malgorTotal)
    print(LABEL .. ": Missing \"Avatar Tyndarius Insignia\" x " .. avatarTotal)
    return false
end

-- Vim, Examen, Anima and Pneuma chain in order (each calls the
-- previous one, as in Skua): own and rank the base class, then
-- hunt Ethereal Essence off anything in towerofdoom10 r8.
function M.vim()
    if completedBefore(8824) then
        print(LABEL .. ": Vim already unlocked")
        return true
    end
    if not M.forgeHelmEnhancement() then return false end
    print(LABEL .. ": unlocking Enhancement: Vim")
    local previousClass = currentClass()
    if not blacksmithing(7) then return false end
    local bought, buyErr = buyAndRankQuestClass(172, "Rogue", previousClass)
    if not bought then
        print(LABEL .. ": " .. tostring(buyErr))
        return false
    end
    local ok = huntTowerEssence(8824, 250)
    if not ok then return false end
    sellQuestClass(172, "Rogue", previousClass)
    print(LABEL .. ": Enhancement Unlocked: Vim")
    return true
end

function M.examen()
    if completedBefore(8825) then
        print(LABEL .. ": Examen already unlocked")
        return true
    end
    if not M.vim() then return false end
    print(LABEL .. ": unlocking Enhancement: Examen")
    local previousClass = currentClass()
    local bought, buyErr = buyAndRankQuestClass(176, "Healer", previousClass)
    if not bought then
        print(LABEL .. ": " .. tostring(buyErr))
        return false
    end
    local ok = huntTowerEssence(8825, 250)
    if not ok then return false end
    sellQuestClass(176, "Healer", previousClass)
    print(LABEL .. ": Enhancement Unlocked: Examen")
    return true
end

function M.anima()
    if completedBefore(8826) then
        print(LABEL .. ": Anima already unlocked")
        return true
    end
    if not M.examen() then return false end
    print(LABEL .. ": unlocking Enhancement: Anima")
    local previousClass = currentClass()
    local bought, buyErr = buyAndRankQuestClass(170, "Warrior", previousClass)
    if not bought then
        print(LABEL .. ": " .. tostring(buyErr))
        return false
    end
    local ok = huntTowerEssence(8826, 650)
    if not ok then return false end
    sellQuestClass(170, "Warrior", previousClass)
    print(LABEL .. ": Enhancement Unlocked: Anima")
    return true
end

function M.pneuma()
    if completedBefore(8827) then
        print(LABEL .. ": Pneuma already unlocked")
        return true
    end
    if not M.anima() then return false end
    print(LABEL .. ": unlocking Enhancement: Pneuma")
    local previousClass = currentClass()
    local bought, buyErr = buyAndRankQuestClass(174, "Mage", previousClass)
    if not bought then
        print(LABEL .. ": " .. tostring(buyErr))
        return false
    end
    local ok = huntTowerEssence(8827, 650)
    if not ok then return false end
    sellQuestClass(174, "Mage", previousClass)
    print(LABEL .. ": Enhancement Unlocked: Pneuma")
    return true
end

function M.absolution()
    if completedBefore(8743) then
        print(LABEL .. ": Absolution already unlocked")
        return true
    end
    print(LABEL .. ": unlocking Enhancement: Absolution")
    if not experience(90) then return false end
    if not goodRep(10) then return false end
    if not blacksmithing(9) then return false end
    local updated, updateErr = Shared.updateChain(5807)
    if not updated then
        print(LABEL .. ": quest 5807 chain did not update: " .. tostring(updateErr))
        return false
    end
    -- Owned Ascended pieces count against the 150 Slimed Sigils.
    local slimeQty = 150
    if bot.inventory.owns("Ascended Paladin") then slimeQty = slimeQty - 100 end
    if bot.inventory.owns("Ascended Paladin Sword") then slimeQty = slimeQty - 50 end
    local steps = {}
    if slimeQty > 0 then
        steps[#steps + 1] = { map = "charredpath", cell = "r5", pad = "Left",
            monster = "Plague Spreader", item = "Slimed Sigil", qty = slimeQty }
    end
    steps[#steps + 1] = { run = function()
        return buyItem(1399, "therift", "Ascended Paladin", 1)
    end }
    steps[#steps + 1] = { run = function()
        return buyItem(1399, "therift", "Ascended Paladin Sword", 1)
    end }
    local ok = runQuest(8743, steps)
    if ok then print(LABEL .. ": Enhancement Unlocked: Absolution") end
    return ok
end

function M.vainglory()
    if completedBefore(8744) then
        print(LABEL .. ": Vainglory already unlocked")
        return true
    end
    if not M.absolution() then return false end
    print(LABEL .. ": unlocking Enhancement: Vainglory")
    if not blacksmithing(9) then return false end
    local ok = runQuest(8744, {
        { run = function() return AweGears.getPauldronRelic() end },
        { run = function()
            return AweGears.getAweRelic({ piece = "Breastplate", quest = 4163,
                fragments = 10, shards = 10, map = "aqlesson", monster = "Carnax" })
        end },
        { run = function()
            return AweGears.getAweRelic({ piece = "Vambrace", quest = 4166,
                fragments = 15, shards = 15, map = "bloodtitan",
                monster = "Ultra Blood Titan" })
        end },
        { run = function()
            return AweGears.getAweRelic({ piece = "Gauntlet", quest = 4169,
                fragments = 25, shards = 5, map = "alteonbattle",
                monster = "ULTRA Alteon" })
        end },
        { run = function()
            return AweGears.getAweRelic({ piece = "Greaves", quest = 4172,
                fragments = 10, shards = 15, map = "bosschallenge",
                monster = "Mutated Void Dragon" })
        end },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Vainglory") end
    return ok
end

function M.avarice()
    if completedBefore(8745) then
        print(LABEL .. ": Avarice already unlocked")
        return true
    end
    if not M.vainglory() then return false end
    print(LABEL .. ": unlocking Enhancement: Avarice")
    if not blacksmithing(9) then return false end
    SevenCirclesWar.main()
    local ok = runQuest(8745, {
        { run = function() return HeadOfTheLegionBeast.indulgence(50) end },
        { run = function() return HeadOfTheLegionBeast.penance(50) end },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Avarice") end
    return ok
end

-- Night Mare Scythe is quest 3270's reward (Yulgar's Lost Scythe
-- off Binky in doomvault r5), but only on a roll (50% in the
-- quest definition), so cycles repeat until it lands, as
-- Skua's loop does. The old single-cycle wait failed the whole
-- Penitence step on the first missed roll.
local function ensureNightMareScythe()
    if bot.inventory.owns("Night Mare Scythe") then return true end
    bot.drop.add("Night Mare Scythe")
    bot.combat.rules("Binky", "rules.binky")
    local ok, err = Shared.cycleQuest(3270, "Night Mare Scythe", 1,
        nil, function()
            return Shared.huntInCell("doomvault", "r5", "Left",
                "Binky", "Yulgar's Lost Scythe", 1, { timeout = false })
        end, { maxStalls = 40 })
    if not ok then return false, err end
    return true
end

function M.penitence()
    if completedBefore(8822) then
        print(LABEL .. ": Penitence already unlocked")
        return true
    end
    if not M.avarice() then return false end
    print(LABEL .. ": unlocking Enhancement: Penitence")
    if not blacksmithing(9) then return false end
    local ok = runQuest(8822, {
        { run = ensureNightMareScythe },
        { map = "frozenlair", monster = "Legion Lich Lord",
          item = "Sapphire Orb", qty = 100 },
        { map = "icewing", monster = "Warlord Icewing",
          item = "Boreal Cavalier Bardiche", qty = 1 },
        { map = "underlair", monster = "ArchFiend DragonLord",
          item = "Void Scale", qty = 13 },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Penitence") end
    return ok
end

function M.lament()
    if completedBefore(8823) then
        print(LABEL .. ": Lament already unlocked")
        return true
    end
    if not M.penitence() then return false end
    print(LABEL .. ": unlocking Enhancement: Lament")
    if not blacksmithing(9) then return false end
    local ok = runQuest(8823, {
        { map = "sepulchurebattle", monster = "ULTRA Sepulchure",
          item = "Doom Heart", qty = 1 },
        { run = function()
            if bot.inventory.owns("Heart of the Sun") then return true end
            if not ThirdSpell.heartOfTheSun() then
                return false, "Heart of the Sun not acquired"
            end
            return true
        end },
        { map = "ashfallcamp", monster = "Smoldur",
          item = "Flame Heart", qty = 10 },
        { run = function() return SlothChapter.main() end },
        { run = function() return MysteriousEgg.ensureHazmatSuit() end },
        { map = "sloth", monster = "Mutated Plague",
          item = "Bloodless Heart", qty = 3 },
    })
    if ok then print(LABEL .. ": Enhancement Unlocked: Lament") end
    return ok
end

local NOT_PORTED = {}

local function notPorted(name)
    print(LABEL .. ": " .. name .. " is not ported yet")
    return false
end

local function selectValue(label)
    local value = MINERVA.inputs[label]
    if value == nil or value == "" then return "None" end
    return tostring(value)
end

function M.main()
    local weapon = selectValue("Weapon Enhancement")
    local cape = selectValue("Cape Enhancement")
    local helm = selectValue("Helm Enhancement")
    if weapon == "None" and cape == "None" and helm == "None" then
        print(LABEL .. ": all enhancements set to None, nothing to do")
        return false
    end

    local ok = true
    if weapon == "All" then
        ok = M.forgeWeaponEnhancement() and ok
        ok = M.lacerate() and ok
        ok = M.smite() and ok
        ok = M.praxis() and ok
        ok = M.herosValiance() and ok
        ok = M.arcanaConcerto() and ok
        ok = M.acheron() and ok
        ok = M.elysium() and ok
        ok = M.dauntless() and ok
        ok = M.ravenous() and ok
    elseif weapon == "Forge Weapon Enhancement" then
        ok = M.forgeWeaponEnhancement() and ok
    elseif weapon == "Lacerate" then
        ok = M.lacerate() and ok
    elseif weapon == "Smite" then
        ok = M.smite() and ok
    elseif weapon == "Praxis" then
        ok = M.praxis() and ok
    elseif weapon == "Hero's Valiance" then
        ok = M.herosValiance() and ok
    elseif weapon == "Arcana's Concerto" then
        ok = M.arcanaConcerto() and ok
    elseif weapon == "Acheron" then
        ok = M.acheron() and ok
    elseif weapon == "Elysium" then
        ok = M.elysium() and ok
    elseif weapon == "Dauntless" then
        ok = M.dauntless() and ok
    elseif weapon == "Ravenous" then
        ok = M.ravenous() and ok
    elseif NOT_PORTED[weapon] then
        ok = notPorted(weapon) and ok
    end

    if cape == "All" or cape == "Forge Cape Enhancement" then
        ok = M.forgeCapeEnhancement() and ok
        if cape == "All" then
            ok = M.absolution() and ok
            ok = M.vainglory() and ok
            ok = M.avarice() and ok
            ok = M.penitence() and ok
            ok = M.lament() and ok
        end
    elseif cape == "Absolution" then
        ok = M.absolution() and ok
    elseif cape == "Vainglory" then
        ok = M.vainglory() and ok
    elseif cape == "Avarice" then
        ok = M.avarice() and ok
    elseif cape == "Penitence" then
        ok = M.penitence() and ok
    elseif cape == "Lament" then
        ok = M.lament() and ok
    elseif NOT_PORTED[cape] then
        ok = notPorted(cape) and ok
    end

    if helm == "All" or helm == "Forge Helm Enhancement" then
        ok = M.forgeHelmEnhancement() and ok
        if helm == "All" then
            ok = M.vim() and ok
            ok = M.examen() and ok
            ok = M.anima() and ok
            ok = M.pneuma() and ok
        end
    elseif helm == "Vim" then
        ok = M.vim() and ok
    elseif helm == "Examen" then
        ok = M.examen() and ok
    elseif helm == "Anima" then
        ok = M.anima() and ok
    elseif helm == "Pneuma" then
        ok = M.pneuma() and ok
    elseif NOT_PORTED[helm] then
        ok = notPorted(helm) and ok
    end

    return ok
end

if IS_MAIN then
    M.main()
end

return M
