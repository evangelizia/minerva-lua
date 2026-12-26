--- name: Arcana Invoker Resource Merge
--- keywords: arcana invoker, resource, merge, arcana, darkon, astravia, magician, priestess, empress, emperor, hierophant, lovers, chariot, justice, hermit, wheel, strength, hanged man, death, temperance, devil, tower, star, moon, sun, judgement, world
--- select[Item]: 1 - The Magician's Desire, 2 - The High Priestess' Intuition, 3 - The Empress' Initiative, 4 - The Emperor's Authority, 5 - The Hierophant's Servitude, 6 - The Lovers' Embrace, 7 - The Chariot's Triumph, 8 - Justice's Righteousness, 9 - The Hermit's Solitude, 10 - Wheel of Fortune's Destiny, 11 - Strength's Fortitude, 12 - The Hanged Man's Discernment, 13 - Death's Mortality, 14 - Temperance's Frugality, 15 - Devilish Temptation, 16 - The Tower's Upheaval, 17 - The Star's Hope, 18 - The Moon's Illusion, 19 - The Sun's Optimism, 20 - Judgement's Absolution, 21 - The World's Voyage
--- input[Quantity]: number, 1

-- Arcana Invoker Resource Merge (shop 2434 in arcana), a port
-- of Darkon/MergeShops/ArcanaInvokerResourceMerge.cs. Costs
-- come from the shop rows at runtime through lib.merge; one
-- of each numbered resource (1-21) turns in per Arcana
-- Invoker story quest (9693-9697). Runs the upfront
-- storylines the way Skua does: Shadow of Doom, Fable
-- Forest, Age of Ruin's Sunlight Zone and the Sepulchure
-- Saga. Fights with the equipped class.
--
-- Taught here: every single-hunt ingredient, the outright
-- buys (BattleMage Armor, Chaotic Healer after the 13 Lords
-- of Chaos, Crowned Skull of Na'al after Infernal Arena),
-- the ten Darkon materials through bots/farm/materials, and
-- the custom loops (Staff of Inversion, Racing Trophy,
-- Ouroboros Scale, Second Chance Coin, Blessed Coffee Cup,
-- Dragon Runestone, Sun Zone Chit, the quest-loop Earth
-- Stone and Fiendish Remains, and the Judgment/Fortitude
-- tonics brewed by bots/farm/potions).
--
-- All 16 sub-merges are taught and forwarded above.
-- Resources 1-21 are farmable today, with one caveat: Termina
-- Temple's Bright Aura row is untaught (BLoD farm not ported;
-- the Battle Cleric row does not need it). Resource 3's quest
-- 7768 unlock comes from the BrightForest scrap farm running
-- Shadows of Chaos first.

local IS_MAIN = bot.isMain()


local Shared = require("lib.shared")
local Voucher = require("lib.gold-voucher")
local ShadowOfDoom = require("bots.story.shadow-of-doom.00-shadow-of-doom")
local FableForest = require("bots.story.fable-forest")
local SunlightZone = require("bots.story.age-of-ruin.03-sunlight-zone")
local SepulchureSaga = require("bots.story.sepulchure-saga.00-sepulchure-saga")
local ChaosLords = require("bots.story.chaos-lords.00-chaos-lords")
local InfernalArena = require("bots.story.queen-of-monsters.12-infernal-arena")
local DarkonReceipt = require("bots.farm.materials.darkons-receipt")
local Teeth = require("bots.farm.materials.teeth")
local LasGratitude = require("bots.farm.materials.las-gratitude")
local AstravianMedal = require("bots.farm.materials.astravian-medal")
local AMelody = require("bots.farm.materials.a-melody")
local BanditsCorrespondence = require("bots.farm.materials.bandits-correspondence")
local SukisPrestige = require("bots.farm.materials.sukis-prestige")
local AncientRemnant = require("bots.farm.materials.ancient-remnant")
local MourningFlower = require("bots.farm.materials.mourning-flower")
local UnfinishedMusicalScore = require("bots.farm.materials.unfinished-musical-score")
local Potions = require("bots.farm.potions")
local MoonlightKhopesh = require("bots.farm.merges.moonlight-khopesh")
local Thirdspell = require("bots.farm.merges.thirdspell")
local ShadowMerge = require("bots.farm.merges.shadow")
local Goose = require("bots.farm.merges.goose")
local BrightForest = require("bots.farm.merges.brightforest")
local CelestialChallenger = require("bots.farm.merges.celestial-challenger")
local SpoilsOfLight = require("bots.farm.merges.spoils-of-light")
local TerminaTemple = require("bots.farm.merges.termina-temple")
local DoomLegacy = require("bots.farm.merges.doom-legacy")
local Crocriver = require("bots.farm.merges.crocriver")
local SuperSlayin = require("bots.farm.merges.super-slayin")
local DreampalaceMerge = require("bots.farm.merges.dreampalace")
local ArchiveOfTime = require("bots.farm.merges.archive-of-time")
local Bonecastle = require("bots.farm.merges.bonecastle")
local CelestialRealm = require("bots.farm.merges.celestial-realm")
local LittleWolves = require("bots.farm.merges.3little-wolves")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function huntMapIdFarm(map, mapId)
    return function(item, quant)
        if owned(item) >= quant then return true end
        bot.travel(map)
        local cell
        for id, row in pairs(engine.placements()) do
            if tonumber(id) == mapId then
                cell = row.cell
                break
            end
        end
        if not cell then
            print("ArcanaInvokerResource: no placement for monster " .. mapId)
            return false
        end
        bot.drop.add(item)
        local ok, err = Shared.huntInCell(map, cell, "Left", mapId, item,
            quant, { timeout = false })
        if not ok then
            print("ArcanaInvokerResource: hunt for " .. item .. " failed: "
                .. tostring(err))
        end
        return ok
    end
end

local function chainHuntFarm(questId, map, monster)
    return function(item, quant)
        if owned(item) >= quant then return true end
        Shared.updateChain(questId)
        bot.drop.add(item)
        local ok, err = Shared.huntMonster(map, monster, item, quant,
            { timeout = false })
        if not ok then
            print("ArcanaInvokerResource: hunt for " .. item .. " failed: "
                .. tostring(err))
        end
        return ok
    end
end

local function staffOfInversion(item, quant)
    if owned(item) >= quant then return true end
    print("ArcanaInvokerResource: farming " .. item .. " to " .. quant
        .. " (holding " .. owned(item) .. ")")
    bot.combat.rules("Escherion", "rules.escherion")
    bot.drop.add(item)
    bot.travel("escherion", "Boss")
    bot.checkpoint()
    while owned(item) < quant do
        local present = bot.monster("Escherion")
        if not present then
            bot.wait(250)
        else
            local result = bot.kill("Escherion", { timeout = 600000 })
            bot.drop.pickup({ item })
            if result ~= "killed" and result ~= "target_lost" then
                bot.wait(250)
            end
        end
    end
    bot.checkpoint(nil)
    return true
end

local function racingTrophy(item, quant)
    -- Quest 746 has no requirements in QuestData; Skua spams
    -- ChainComplete(746) for stacks of 10 trophies per turn-in.
    if owned(item) >= quant then return true end
    bot.drop.add(item)
    local stalls = 0
    while owned(item) < quant do
        local q, err = Shared.acceptQuest(746)
        if not q then
            print("ArcanaInvokerResource: quest 746 did not accept: "
                .. tostring(err))
            return false
        end
        local before = owned(item)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            print("ArcanaInvokerResource: quest 746 turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        if owned(item) > before then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                print("ArcanaInvokerResource: Racing Trophy did not arrive "
                    .. "after turn-in, stopping at " .. owned(item) .. "/"
                    .. quant)
                return false
            end
        end
    end
    return true
end

local function tempHave(name)
    return bot.inventory.count(name, { temp = true }) >= 1
end

local function ouroborosScale(item, quant)
    -- Quest 9443 (Cocooned Gold) per scale: Bellona/Sleih in
    -- camlan r9 (placements 22/23, missing drop first), then
    -- Metamorphosis Maw for the Alchemic Snake Scale.
    if owned(item) >= quant then return true end
    bot.drop.add("Bellona's Edict of War")
    bot.drop.add("Sleih's Changeling Records")
    bot.drop.add(item)
    while owned(item) < quant do
        local q, err = Shared.acceptQuest(9443)
        if not q then
            print("ArcanaInvokerResource: quest 9443 did not accept: "
                .. tostring(err))
            return false
        end
        bot.travel("camlan", "r9", "Left")
        bot.checkpoint()
        while not tempHave("Bellona's Edict of War")
            or not tempHave("Sleih's Changeling Records") do
            if bot.cell() ~= "r9" then
                bot.travel("camlan", "r9", "Left")
            end
            local bellona = bot.monster(22)
            local sleih = bot.monster(23)
            if not tempHave("Bellona's Edict of War") and bellona then
                bot.kill(22, { timeout = 120000 })
            elseif not tempHave("Sleih's Changeling Records") and sleih then
                bot.kill(23, { timeout = 120000 })
            elseif bellona then
                bot.kill(22, { timeout = 120000 })
            elseif sleih then
                bot.kill(23, { timeout = 120000 })
            else
                bot.wait(250)
            end
            bot.wait(200)
        end
        local ok, huntErr = Shared.huntMonster("camlan",
            "Metamorphosis Maw", "Alchemic Snake Scale", 1,
            { timeout = false, quest = q })
        if not ok then
            print("ArcanaInvokerResource: hunt Alchemic Snake Scale failed: "
                .. tostring(huntErr))
            bot.checkpoint(nil)
            return false
        end
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        bot.checkpoint(nil)
        if not turned then
            print("ArcanaInvokerResource: quest 9443 turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        q.waitChain()
    end
    return true
end

local function loopQuest(item, quant, questId, choice, round)
    if owned(item) >= quant then return true end
    bot.drop.add(item)
    while owned(item) < quant do
        local q, err = Shared.acceptQuest(questId)
        if not q then
            print("ArcanaInvokerResource: quest " .. questId
                .. " did not accept: " .. tostring(err))
            return false
        end
        local ok, roundErr = round(q)
        if not ok then
            print("ArcanaInvokerResource: " .. tostring(roundErr))
            return false
        end
        local turned, turnErr = Shared.turnIn(q, {
            register_rewards = true, choice = choice })
        if not turned then
            print("ArcanaInvokerResource: quest " .. questId
                .. " turn-in failed: " .. tostring(turnErr))
            return false
        end
        q.waitChain()
    end
    return true
end

local function secondChanceCoin(item, quant)
    return loopQuest(item, quant, 7781, "Second Chance Coin", function(q)
        local shop = bot.shop(1926, "onsen")
        local bought, buyErr = shop:buy("Gachapon Coin", 1)
        if not bought then
            return false, "could not buy Gachapon Coin: " .. tostring(buyErr)
        end
        return Shared.huntItem("yokaigrave", {
            monster = "Skello Kitty", item = "Skello Kitty Bone", qty = 1,
        }, { timeout = false, quest = q })
    end)
end

local function blessedCoffeeCup(item, quant)
    return loopQuest(item, quant, 5405, "Blessed Coffee Cup", function(q)
        return Shared.huntItem("sandsea", {
            monster = "Oasis Monkey", item = "Pally Luwak Beans", qty = 1,
        }, { timeout = false, quest = q })
    end)
end

local function sunZoneChit(item, quant)
    if owned(item) >= quant then return true end
    bot.drop.add(item)
    print("ArcanaInvokerResource: farming " .. item .. " to " .. quant
        .. " (holding " .. owned(item) .. ")")
    while owned(item) < quant do
        local q, err = Shared.acceptQuest(9252)
        if not q then
            print("ArcanaInvokerResource: quest 9252 did not accept: "
                .. tostring(err))
            return false
        end
        local remaining = quant - owned(item)
        local big = remaining >= 35
        local hunts = {
            { map = "sunlightzone", monster = "Marine Snow",
              item = "Marine Sample", qty = big and 5 or 1 },
            { map = "sunlightzone", cell = "r9", pad = "Left",
              item = "seraphic sample", qty = big and 50 or 10 },
            { map = "sunlightzone", cell = "r8", pad = "Left",
              item = "infernal sample", qty = big and 50 or 10 },
        }
        for _, need in ipairs(hunts) do
            local ok, huntErr = Shared.huntItem("sunlightzone", need,
                { timeout = false, quest = q })
            if not ok then
                print("ArcanaInvokerResource: hunt " .. need.item
                    .. " failed: " .. tostring(huntErr))
                return false
            end
        end
        local data = q.data()
        local choices = data and data.reward_items and data.reward_items.itemsC or {}
        local bestId, bestQty
        for _, row in ipairs(choices) do
            if row.name == item and (row.qty or 1) > (bestQty or 0) then
                bestId, bestQty = row.item_id, row.qty or 1
            end
        end
        local times = q.maxTurnIns()
        local turned, turnErr = Shared.turnIn(q, {
            register_rewards = true, choice = bestId, times = times })
        if not turned then
            print("ArcanaInvokerResource: quest 9252 turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        q.waitChain()
        bot.wait(250)
    end
    return true
end

local function dragonRunestone(item, quant)
    if owned(item) >= quant then return true end
    local missing = quant - owned(item)
    local ok, err = Voucher.buy("100k", missing)
    if not ok then
        print("ArcanaInvokerResource: could not buy Gold Voucher 100k: "
            .. tostring(err))
        return false
    end
    local bought, buyErr = bot.shop(395, "alchemyacademy")
        :buy(item, missing)
    if not bought then
        print("ArcanaInvokerResource: could not buy " .. item .. ": "
            .. tostring(buyErr))
        return false
    end
    return Shared.waitFor(item, quant, { timeout = 10000 })
end

local function chaoticHealer(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = pcall(function() return ChaosLords.main() end)
    if not ok then
        print("ArcanaInvokerResource: 13 Lords of Chaos did not complete: "
            .. tostring(err))
        return false
    end
    return bot.shop(891, "newfinale"):buy(item, quant) ~= false
end

local function crownedSkull(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = pcall(function() return InfernalArena.main() end)
    if not ok then
        print("ArcanaInvokerResource: Infernal Arena did not complete: "
            .. tostring(err))
        return false
    end
    return bot.shop(2336, "infernalarena"):buy(item, quant) ~= false
end

local function darkonFarm(module)
    return function(item, quant)
        if owned(item) >= quant then return true end
        local ok, err = module.farm(quant)
        if not ok then
            print("ArcanaInvokerResource: farming " .. item .. " failed: "
                .. tostring(err))
        end
        return ok
    end
end

local CHAINED_RUNE = { kind = "hunt", map = "archportal",
    monster = "High Legion Inquisitor" }

local INGREDIENTS = {
    ["Staff of Inversion"] = { kind = "farm", farm = staffOfInversion },
    -- the 100k gold row in shop 749 (Skua's shopItemID 12773);
    -- the AC row shares the name and item, so buy by shop row
    ["BattleMage Armor"] = { kind = "buy", shopId = 749, map = "castleroof",
        shopItemId = 12773 },
    ["Nightlocke War Staff"] = { map = "aqw3d", cell = "r13", pad = "Left",
        monster = "Nightlocke Staff" },
    ["Calamitous Warlic's Tome"] = { map = "ruinedcrown", cell = "r10",
        pad = "Left", monster = "Calamitous Warlic" },
    ["Dishpan Cleric Costume"] = { map = "cleric", cell = "Frame3",
        pad = "Left", monster = "Chaos Dragon" },
    ["Chaotic Healer"] = { kind = "farm", farm = chaoticHealer },
    ["Amia's Cult Secret"] = { map = "fotia", cell = "r6", pad = "Left",
        monster = "Amia the Cult Leader" },
    ["Fragment of the Queen"] = { kind = "farm",
        farm = chainHuntFarm(8094, "transformation", "Queen of Monsters") },
    ["Empress' Finger's Ring"] = { kind = "farm",
        farm = huntMapIdFarm("firstobservatory", 13) },
    ["King Klunk's Crown"] = { id = 13374, map = "evilwarnul",
        monster = "Laken" },
    ["Crowned Skull of Na'al"] = { kind = "farm", farm = crownedSkull },
    ["Judgment Tonic"] = { kind = "farm", farm = Potions.brew },
    ["Fortitude Tonic"] = { kind = "farm", farm = Potions.brew },
    ["Celestial Khopesh"] = { kind = "merge", shop = MoonlightKhopesh },
    ["Armor of the Sun"] = { kind = "merge", shop = Thirdspell },
    ["Enchanted Lance of Doom Reborn"] = { kind = "merge",
        shop = ShadowMerge },
    ["Queen's Sage Scythe"] = { kind = "merge", shop = Goose },
    ["ShadowFlame Empress"] = { kind = "merge", shop = BrightForest },
    ["Blessed Abezeth"] = { kind = "merge", shop = CelestialChallenger },
    ["Inquisitor of the Light"] = { kind = "merge", shop = SpoilsOfLight },
    ["Battle Cleric of the Dragon"] = { kind = "merge",
        shop = TerminaTemple },
    ["Zealous Crown"] = { kind = "merge", shop = DoomLegacy },
    ["Sphinx Sentinel"] = { kind = "merge", shop = Crocriver },
    ["Enchanted Martial Artist's Gi"] = { kind = "merge",
        shop = SuperSlayin },
    ["Strong Axe of Golmoth"] = { kind = "merge", shop = DreampalaceMerge },
    ["Divine Guardian Of Aegis"] = { kind = "merge",
        shop = ArchiveOfTime },
    ["Enchanted DeathKnight"] = { kind = "merge", shop = Bonecastle },
    ["Celestial Wings of Guiding"] = { kind = "merge",
        shop = CelestialRealm },
    ["Arcangrove Tower House"] = { kind = "merge",
        shop = LittleWolves },
    ["Lich Emperor's Catalyst"] = { id = 85458, map = "warundead",
        monster = "Lich Emperor" },
    ["Chaos Weaver Cleric's Doctrine"] = { map = "chaosweb",
        monster = "ChaosWeaver Cleric" },
    ["Love Token"] = { map = "battlewedding",
        monster = "Platinum Mech Dragon" },
    ["Time Heart"] = { map = "portalmazec", monster = "Vorefax" },
    ["Storm Heart"] = { map = "pride", monster = "Valsarian" },
    ["Mercutio's Heart"] = { map = "mercutio", monster = "Mercutio" },
    ["Racing Trophy"] = { kind = "farm", farm = racingTrophy },
    ["Dread Deadmoor BattleAxe"] = { map = "deadmoor",
        monster = "Lucid Nightmare" },
    ["SMU Brutalcorn's Horn"] = { map = "ultrabrutalcorn",
        monster = "SMU BrutalCorn" },
    ["Ouroboros Scale"] = { kind = "farm", farm = ouroborosScale },
    ["Libran Scales"] = { map = "lightoviacave",
        monster = "Imbalanced Mage" },
    ["Akriloth's Scale"] = { map = "shadowstrike", monster = "Sepulchuroth" },
    ["ArchFiend DragonKnight's Scale"] = { map = "underlair",
        monster = "ArchFiend DragonKnight" },
    ["Fa's Gamer Fuel"] = { map = "garden", monster = "Fa" },
    ["ARTX 3090 Controller"] = { map = "mverse",
        monster = "Major Mushroom" },
    ["Soulseeker's Grim Hood"] = { map = "marsh2", monster = "Soulseeker" },
    ["Nothing's Solus"] = { map = "pocketdimension", monster = "Nothing" },
    ["Lucky Pet"] = { map = "pilgrimage", monster = "Lucky" },
    ["Second Chance Coin"] = { kind = "farm", farm = secondChanceCoin },
    ["Treasure Chest"] = { map = "finalbattle", cell = "r2", pad = "Left" },
    ["Divine Elixir"] = { map = "poisonforest",
        monster = "Xavier Lionfang" },
    ["Ultra Lobthulu's Fortune"] = { map = "ultralob",
        monster = "Ultra Lobthulhu" },
    ["Strong Drag's Intact Wing"] = { map = "dracocon",
        monster = "Strong Drag" },
    ["Chained Rune Bonebreaker"] = CHAINED_RUNE,
    ["Chained Rune Bonebreakers"] = CHAINED_RUNE,
    ["Noble Sacrifice"] = { kind = "farm",
        farm = huntMapIdFarm("necrodungeon", 48) },
    ["The Answer"] = { map = "battlefowl", monster = "Zeuster Projection" },
    ["Astero's Insight"] = { map = "fortressdelve", monster = "Astero" },
    ["Death's Oversight"] = { map = "shadowattack", cell = "Boss",
        pad = "Left", monster = "Death" },
    ["Death Pit Arena Medal"] = { map = "deathpit",
        monster = "Training Dummy" },
    ["Super Death's Scythe Fragment"] = { map = "superdeath",
        monster = "Super Death" },
    ["Blessed Coffee Cup"] = { kind = "farm", farm = blessedCoffeeCup },
    ["Northern Crown"] = { map = "snowmore", monster = "Jon S'NOOOOOOO" },
    ["Azkorath's Wing"] = { map = "infernalspire", monster = "Azkorath" },
    ["Fiendish Outlaw"] = { map = "fiendpast", monster = "Dage the Lich" },
    ["Fiendish Remains"] = { kind = "quest", quest = 9532,
        needs = {
            { map = "voidrefuge", monster = "Paladin Ascendant",
              item = "Sussurating Helm", qty = 3 },
            { map = "voidrefuge", monster = "Nation Outrider",
              item = "Scarred Coin", qty = 8 },
            { map = "voidrefuge", monster = "Carnage",
              item = "Carnage's Ichor", qty = 1 },
        } },
    ["Glass Horns"] = { map = "ashfallcamp", monster = "Blackrawk" },
    ["Fiend Champion's Spike"] = { map = "originul",
        monster = "Fiend Champion" },
    ["Earth Stone"] = { kind = "quest", quest = 3317,
        needs = {
            { map = "fableforest", monster = "Earth Elemental",
              item = "Earth Aura", qty = 5 },
            { map = "fableforest", monster = "Undead Satyr",
              item = "Satyr Hoof", qty = 5 },
        } },
    ["Dragon Runestone"] = { kind = "farm", farm = dragonRunestone },
    ["Nevanna's Revelation"] = { map = "gaiazor", monster = "Nevanna" },
    ["Star Scrap"] = { map = "starsinc", monster = "Star Sprites" },
    ["Rising Star Token"] = { map = "herolobby",
        monster = "Training Partner" },
    ["Dark Stars"] = { map = "deadlines", monster = "Eternal Dragon" },
    ["Star Sapphire Fragment"] = { map = "skytower",
        monster = "Star Sapphire" },
    ["Moon Rock Fragments"] = { map = "lunacove", cell = "r2", pad = "Right" },
    ["Blood Moon Warrior"] = { map = "marchosiasfight",
        monster = "Marchosias" },
    ["The Moon's Reflection"] = { kind = "farm",
        farm = chainHuntFarm(8000, "astravia", "The Moon") },
    ["Golden Sun Seal"] = { map = "titanattack",
        monster = "Titanic Paladin" },
    ["Sun Zone Chit"] = { kind = "farm", farm = sunZoneChit },
    ["The Sun's Enlightenment"] = { kind = "farm",
        farm = chainHuntFarm(8256, "astraviacastle", "The Sun") },
    ["Trumpet"] = { map = "astraviajudge", monster = "Trumpeter" },
    ["Minos' Sentence"] = { map = "judgement", monster = "Minos" },
    ["Darkon's Receipt"] = { kind = "farm", farm = darkonFarm(DarkonReceipt) },
    ["Teeth"] = { kind = "farm", farm = darkonFarm(Teeth) },
    ["La's Gratitude"] = { kind = "farm", farm = darkonFarm(LasGratitude) },
    ["Astravian Medal"] = { kind = "farm", farm = darkonFarm(AstravianMedal) },
    ["A Melody"] = { kind = "farm", farm = darkonFarm(AMelody) },
    ["Bandit's Correspondence"] = { kind = "farm",
        farm = darkonFarm(BanditsCorrespondence) },
    ["Suki's Prestige"] = { kind = "farm", farm = darkonFarm(SukisPrestige) },
    ["Ancient Remnant"] = { kind = "farm", farm = darkonFarm(AncientRemnant) },
    ["Mourning Flower"] = { kind = "farm", farm = function(item, quant)
        if owned(item) >= quant then return true end
        local ok, err = MourningFlower.farm(quant, 0)
        if not ok then
            print("ArcanaInvokerResource: farming Mourning Flower failed: "
                .. tostring(err))
        end
        return ok
    end },
    ["Unfinished Musical Score"] = { kind = "farm",
        farm = darkonFarm(UnfinishedMusicalScore) },
}

local function prerequisites(item)
    for _, story in ipairs({
        { name = "Shadow of Doom", mod = ShadowOfDoom },
        { name = "Fable Forest", mod = FableForest },
        { name = "Sunlight Zone", mod = SunlightZone },
        { name = "Sepulchure Saga", mod = SepulchureSaga },
    }) do
        local ok, err = pcall(function() return story.mod.main() end)
        if not ok then
            print("ArcanaInvokerResource: " .. story.name
                .. " story did not complete: " .. tostring(err))
            return false
        end
    end
    return true
end

local M = require("lib.merge").create({
    label = "Arcana Invoker Resource Merge",
    shop = 2434,
    map = "arcana",
    defaultItem = "1 - The Magician's Desire",
    prerequisites = prerequisites,
    ingredients = INGREDIENTS,
})

if IS_MAIN then
    M.main()
end

return M
