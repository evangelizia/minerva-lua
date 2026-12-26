--- name: Radiant Goddess of War
--- keywords: radiant goddess of war, rgow, goddess of war, ultra speaker, malgor insignia, throne of darkness, doomknight, hollowborn, war blade, goddess

-- Radiant Goddess of War, ported from Skua's RGOWMergePrereq.cs and
-- RGOWQuestPrereq.cs: the Ultra Speaker merge chain for Goddess Of War,
-- the six armors that unlock The Goddess of War (9184), then the final
-- turn-in of Goddess Of War and five Malgor Insignia.
--
-- Malgor Insignia comes from Ultra Speaker (quest 9173, five per weekly
-- turn-in), which no Minerva bot kills. The whole insignia cost is checked
-- before any farm starts and a shortfall stops with the counts and weeks
-- missing: run Ultra Speaker first, then rerun this script.
--
-- Reused instead of reimplemented: Shadows of War (the whole saga through
-- Mana Cradle), Mana Cradle and Fire Avatar merges (Acquiescence, Elemental
-- Core, Dragon's Tear, Fire Avatar's Favor), Cragglerock (Rainbow
-- Moonstone), Dragonslayer General (Enchanted Scales), Blinding Light of
-- Destiny (BLoD, Brilliant Aura, Blinding Aura, Loyal Spirit Orb), Fire
-- Champion's Armor, Awescended, Malgor's Armor Set, Drakath Armor and
-- Original Drakath Armor (eternal-drakath-set), Champion Drakath,
-- Tercessuinotlim unlock, Supplies, Unidentified 13, Totem of Nulgath,
-- DoomVault A/B, Temple Siege, and the Sparrow's Blood/DoomWood/Good/Evil/
-- Chaos Militia reputation farms.
--
-- Not ported, matching the other ports: Skua's class swaps, publicRoom
-- hunts and gold boosts. Fights use the equipped class, so bring a
-- solo-capable one for the bosses.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "RadiantGoddessOfWar"

local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local GoldFarm = require("bots.farm.gold-farm")
local Voucher = require("lib.gold-voucher")
local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")
local ManaCradle = require("bots.farm.merges.mana-cradle")
local FireAvatar = require("bots.farm.merges.fire-avatar")
local Cragglerock = require("bots.farm.merges.cragglerock")
local LagunaBeach = require("bots.story.shadows-of-chaos.03-laguna-beach")
local FireChampionsArmor = require("bots.items.boosted.fire-champions-armor")
local Awescended = require("bots.items.boosted.awe-ascension")
local MalgorsArmorSet = require("bots.items.boosted.malgors-armor-set")
local EternalDrakath = require("bots.items.boosted.eternal-drakath-set")
local BlindingLight = require("bots.items.boosted.blinding-light-of-destiny")
local SpiritOrb = require("bots.farm.materials.spirit-orb")
local DragonslayerGeneral = require("bots.class.dragonslayer-general")
local BaseDragonslayer = require("bots.class.dragonslayer")
local RankUp = require("bots.farm.rank-up-class")
local SparrowsBlood = require("bots.dailies.sparrows-blood")
local DoomwoodRep = require("bots.rep.doomwood")
local GoodRep = require("bots.rep.good")
local EvilRep = require("bots.rep.evil")
local ChaosMilitia = require("bots.rep.chaos-militia")
local ChampionDrakath = require("bots.bosses.champion-drakath")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local TotemOfNulgath = require("bots.farm.nation.totem-of-nulgath")
local DoomVault = require("bots.story.doomvault.doomvault")
local DoomVaultB = require("bots.story.doomvault.doomvaultb")
local TempleSiege = require("bots.story.temple-delve.01-temple-siege")
local TowerOfDoom = require("bots.story.tower-of-doom")

local RGOW = "Radiant Goddess of War"
local GODDESS = "Goddess Of War"
local PRESTIGE = "Goddess Of War Prestige Cloak"
local BLADES = "Goddess Of War Blades"
local CLOAK = "Goddess of War Cloak"
local INSIGNIA = "Malgor Insignia"
local DOOMBLADE_ID = 65841
local ICE_SHARD_ID = 43712
local DRAGON_SCALE_ID = 11475
local RANK_10_CP = 302500
local ULTRA_SHOP = 2248
local ULTRA_MAP = "ultraspeaker"

local WAR_BLADES = {
    "War Blade of Courage",
    "War Blade of Power",
    "War Blade of Speed",
    "War Blade of Strength",
    "War Blade of Wisdom",
}

local ACCEPT_ARMORS = {
    "Void Beetle Warlord",
    "Empowered Drakath Armor",
    "Classic Hollowborn Paladin Armor",
    "Fire Champion's Armor",
    "Awescended",
    "Malgor the ShadowLord",
}

local ARTIX_PARTS = {
    "Chickencow Claw",
    "Cysero's Doom Sock",
    "Death's Cursed Hourglass",
    "Dragon Khan's Corrupt Scepter",
    "Sir Ver's Broken Power Button",
    "Unholy Wasabi",
    "Zorbak's Staff Skull",
}

local function say(text)
    print(LABEL .. ": " .. text)
end

local function owns(item)
    return bot.inventory.owns(item)
end

local function countAll(item)
    bot.inventory.ensureBank()
    return bot.inventory.count(item)
        + bot.inventory.count(item, "bank")
        + bot.inventory.count(item, "house")
end

local function ensureGold(amount)
    local gold = tonumber(engine.player.gold) or 0
    if gold >= amount then return true end
    say("farming gold to " .. amount)
    if not GoldFarm.farm(amount) then
        return false, "gold farm stopped short of " .. amount
    end
    return true
end

-- Draws turn-in items from the bank and unequips them when the client
-- would otherwise refuse the quest turn-in.
local function ensureBagItem(item, qty)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    local _, bankErr = Shared.withdrawBank(item)
    if bot.inventory.count(item) >= qty then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(item)
        if not ok then
            return false, "could not unequip " .. tostring(item)
                .. ": " .. tostring(err)
        end
        local spent = 0
        while bot.inventory.count(item) < qty and spent < 5000 do
            spent = spent + bot.wait(100)
        end
    end
    if bot.inventory.count(item) >= qty then return true end
    return false, "only " .. bot.inventory.count(item) .. "/" .. qty
        .. " " .. tostring(item) .. " in the bag"
        .. (bankErr and (": " .. tostring(bankErr)) or "")
end

local function seasonalActive(map)
    local ok = pcall(bot.travel, map)
    if not ok then return false end
    return bot.player.map ~= nil
        and tostring(bot.player.map):lower() == map:lower()
end

local function pcallMain(label, fn)
    local called, result = pcall(fn)
    if not called then
        return false, label .. " failed: " .. tostring(result)
    end
    if result == false then
        return false, label .. " did not complete"
    end
    return true
end

----------------------------------------
-- Ultra Speaker gate
----------------------------------------

local function malgorInsigniaNeeded()
    local needed = 5
    if not owns(GODDESS) and not owns(PRESTIGE) then
        if not owns(BLADES) then
            for _, blade in ipairs(WAR_BLADES) do
                if not owns(blade) then needed = needed + 7 end
            end
        end
        if not owns(CLOAK) then needed = needed + 10 end
    end
    return needed
end

local function checkMalgorInsignias()
    local needed = malgorInsigniaNeeded()
    local have = countAll(INSIGNIA)
    if have >= needed then return true end
    local missing = needed - have
    local weeks = math.ceil(missing / 5)
    say("Malgor Insignia " .. have .. "/" .. needed
        .. " (" .. missing .. " short).")
    say("Malgor Insignia comes from Ultra Speaker (quest 9173, 5 per"
        .. " weekly turn-in). Our bots cannot kill this ultra; run Ultra"
        .. " Speaker first, about " .. weeks
        .. " more weekly turn-in(s), then rerun.")
    return false, "ultra: Malgor Insignia " .. have .. "/" .. needed
end

----------------------------------------
-- Shared helpers
----------------------------------------

local function ensureHumanSouls(q, qty)
    if ensureBagItem("Human Soul", qty) then return true end
    bot.drop.add("Human Soul")
    local ok, err = Shared.huntInCell("noxustower", "r13", "Left", nil,
        "Human Soul", qty, { timeout = false, quest = q })
    if not ok then
        return false, "Human Soul hunt failed: " .. tostring(err)
    end
    return true
end

local function ensureBlindingLight()
    if owns("Blinding Light of Destiny") then return true end
    say("Blinding Light of Destiny")
    local ok, err, capped = BlindingLight.getBLoD({ method = "Fewest Hours" })
    if not ok then
        return false, "Blinding Light of Destiny: " .. tostring(err)
            .. (capped and " (capped, rerun later)" or "")
    end
    return true
end

local function ensureBlindingAura(quant)
    quant = quant or 1
    if Shared.ensureBag("Blinding Aura", quant) then return true end
    local ok, err = BlindingLight.blindingAura(quant)
    if ok then return true end
    local hasWeapon = bot.inventory.owns(40187)
    if not hasWeapon then
        for _, weapon in ipairs({ "Scythe", "Blade", "Broadsword",
            "Bow", "Mace", "Daggers" }) do
            if bot.inventory.owns("Blinding " .. weapon .. " of Destiny") then
                hasWeapon = true
                break
            end
        end
    end
    if not hasWeapon then
        local got, wErr = BlindingLight.getBlindingWeapon("Mace")
        if not got then
            return false, "Blinding Mace of Destiny: " .. tostring(wErr)
        end
        ok, err = BlindingLight.blindingAura(quant)
        if ok then return true end
    end
    return false, "Blinding Aura: " .. tostring(err)
end

local function ensureNationMaterials(list)
    for _, need in ipairs(list) do
        local item, qty = need[1], need[2]
        if not ensureBagItem(item, qty) then
            local ok, err = Supplies.ensureMaterial(item, qty)
            if not ok then return false, item .. ": " .. tostring(err) end
            ok, err = ensureBagItem(item, qty)
            if not ok then return false, item .. " not in bag: " .. tostring(err) end
        end
    end
    return true
end

local function ensureTercess()
    local ok, err = Tercessuinotlim.ensureUnlocked()
    if not ok then return false, "tercessuinotlim: " .. tostring(err) end
    return true
end

local function ensureUnidentified25()
    if ensureBagItem("Unidentified 25", 1) then return true end
    local ok, err = ensureTercess()
    if not ok then return false, err end
    ok, err = ensureGold(15000000)
    if not ok then return false, err end
    ok, err = Shared.buyAndWait(1951, "tercessuinotlim",
        "Unmoulded Fiend Essence")
    if not ok then
        return false, "Unmoulded Fiend Essence buy failed: " .. tostring(err)
    end
    ok, err = Shared.buyAndWait(1951, "tercessuinotlim", "Unidentified 25")
    if not ok then
        return false, "Unidentified 25 merge failed: " .. tostring(err)
    end
    ok, err = ensureBagItem("Unidentified 25", 1)
    if not ok then return false, "Unidentified 25: " .. tostring(err) end
    return true
end

----------------------------------------
-- Hollowborn Paladin chain (7556-7560)
----------------------------------------

local function ensureHardcoreContract()
    if owns("Lae's Hardcore Contract") then return true end
    say("Lae's Hardcore Contract (7556)")
    if not Shared.ensureBag("Soul Potion", 1) then
        local ok, err = ensureGold(2500300)
        if not ok then return false, err end
        ok, err = Voucher.buy("500k", 5)
        if not ok then return false, "Gold Voucher 500k: " .. tostring(err) end
        ok, err = Shared.ensureBag("Gold Voucher 500k", 5)
        if not ok then
            return false, "Gold Voucher 500k not in bag: " .. tostring(err)
        end
        ok, err = Shared.buyAndWait(2036, "alchemyacademy", "Soul Potion")
        if not ok then return false, "Soul Potion buy failed: " .. tostring(err) end
    end
    local ok, err = ensureHumanSouls(nil, 50)
    if not ok then return false, err end
    if not ensureBagItem("Fallen Soul", 13) then
        bot.drop.add("Fallen Soul")
        ok, err = Shared.huntInCell("doomwood", "r10", "Right",
            "Undead Paladin", "Fallen Soul", 13, { timeout = false })
        if not ok then return false, "Fallen Soul hunt failed: " .. tostring(err) end
    end
    local q, acceptErr = Shared.acceptQuest(7556)
    if not q then
        return false, "quest 7556 did not accept: " .. tostring(acceptErr)
    end
    ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then return false, "quest 7556 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor("Lae's Hardcore Contract", 1, { timeout = 5000 }) then
        return false, "Lae's Hardcore Contract did not arrive"
    end
    return true
end

local function ensureHollowbornPaladin()
    if owns("Hollowborn Paladin") then return true end
    local ok, err = ensureHardcoreContract()
    if not ok then return false, err end
    say("Hollowborn Paladin (7557)")
    if not Shared.ensureBag("Sparrow's Blood", 1) then
        local got, spErr, capped = SparrowsBlood.ensure()
        if not got then
            return false, "Sparrow's Blood: " .. tostring(spErr)
                .. (capped and " (daily 803 done, rerun tomorrow)" or "")
        end
    end
    if not Shared.ensureBag("Brilliant Aura", 1) then
        ok, err = BlindingLight.brilliantAura(1)
        if not ok then return false, "Brilliant Aura: " .. tostring(err) end
        ok, err = Shared.ensureBag("Brilliant Aura", 1)
        if not ok then return false, "Brilliant Aura: " .. tostring(err) end
    end
    if not ensureBagItem("Dark Arts Scholar", 1) then
        if not DoomwoodRep.main(3) then
            return false, "DoomWood rank 3 did not complete"
        end
        ok, err = ensureGold(20000)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(277, "lightguard", "Dark Arts Scholar")
        if not ok then
            return false, "Dark Arts Scholar buy failed: " .. tostring(err)
        end
    end
    if not ensureBagItem("Gem of Superiority", 1) then
        bot.drop.add("Gem of Superiority")
        ok, err = Shared.huntMonster("shadowblast", "Legion Fenrir",
            "Gem of Superiority", 1, { timeout = false })
        if not ok then
            return false, "Gem of Superiority hunt failed: " .. tostring(err)
        end
    end
    if not Shared.ensureBag("Exalted Paladin Seal", 1) then
        if not GoodRep.main(10) then
            return false, "Good rank 10 did not complete"
        end
        ok, err = ensureGold(500000)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(1308, "darkthronehub",
            "Exalted Paladin Seal")
        if not ok then
            return false, "Exalted Paladin Seal buy failed: " .. tostring(err)
        end
    end
    if not ensureBagItem("Condensed Mana", 1) then
        bot.drop.add("Condensed Mana")
        ok, err = Shared.huntMonster("timevoid", "Unending Avatar",
            "Condensed Mana", 1, { timeout = false })
        if not ok then
            return false, "Condensed Mana hunt failed: " .. tostring(err)
        end
    end
    ok, err = ensureHumanSouls(nil, 200)
    if not ok then return false, err end
    for _, need in ipairs({
        { "Lae's Hardcore Contract", 1 },
        { "Sparrow's Blood", 1 },
        { "Brilliant Aura", 1 },
        { "Dark Arts Scholar", 1 },
        { "Gem of Superiority", 1 },
        { "Exalted Paladin Seal", 1 },
        { "Condensed Mana", 1 },
        { "Human Soul", 200 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then
            return false, need[1] .. " not ready: " .. tostring(berr)
        end
    end
    local q, acceptErr = Shared.acceptQuest(7557)
    if not q then
        return false, "quest 7557 did not accept: " .. tostring(acceptErr)
    end
    ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then return false, "quest 7557 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor("Hollowborn Paladin", 1, { timeout = 5000 }) then
        return false, "Hollowborn Paladin did not arrive"
    end
    return true
end

local function ensureDarkAuraGem()
    if Shared.ensureBag("Dark Aura Gem", 1) then return true end
    if not owns("Enchanted Victory Blade") then
        if not owns("Silver Victory Blade") then
            local ok, err = Shared.buyAndWait(1213, "river",
                "Silver Victory Blade")
            if not ok then
                return false, "Silver Victory Blade buy failed: "
                    .. tostring(err)
            end
        end
        if not owns("Enchantment Rune") then
            local ok, err = ensureBagItem("Silver Victory Blade", 1)
            if not ok then return false, err end
            local q, acceptErr = Shared.acceptQuest(4811)
            if not q then
                return false, "quest 4811 did not accept: "
                    .. tostring(acceptErr)
            end
            bot.drop.add({ "Ravenwing Scroll", "Unseeing Eye",
                "Shard of Diamond Blade" })
            local hunted, huntErr = Shared.huntMonster("graveyard",
                "Skeletal Viking", "Ravenwing Scroll", 1,
                { timeout = false, temp = true, quest = q })
            if not hunted then
                return false, "Ravenwing Scroll hunt failed: "
                    .. tostring(huntErr)
            end
            hunted, huntErr = Shared.huntMonster("graveyard",
                "Skeletal Warrior", "Unseeing Eye", 3,
                { timeout = false, temp = true, quest = q })
            if not hunted then
                return false, "Unseeing Eye hunt failed: " .. tostring(huntErr)
            end
            hunted, huntErr = Shared.huntMonster("graveyard",
                "Big Jack Sprat", "Shard of Diamond Blade", 5,
                { timeout = false, temp = true, quest = q })
            if not hunted then
                return false, "Shard of Diamond Blade hunt failed: "
                    .. tostring(huntErr)
            end
            local turned, turnErr = Shared.turnIn(q,
                { register_rewards = true })
            if not turned then
                return false, "quest 4811 turn-in failed: "
                    .. tostring(turnErr)
            end
            if not Shared.waitFor("Enchantment Rune", 1, { timeout = 5000 }) then
                return false, "Enchantment Rune did not arrive after quest 4811"
            end
        end
        local ok, err = ensureBagItem("Enchantment Rune", 1)
        if not ok then return false, err end
        ok, err = ensureBagItem("Silver Victory Blade", 1)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(1213, "river", "Enchanted Victory Blade")
        if not ok then
            return false, "Enchanted Victory Blade merge failed: "
                .. tostring(err)
        end
    end
    local ok, err = ensureBagItem("Enchanted Victory Blade", 1)
    if not ok then return false, err end
    local q, acceptErr = Shared.acceptQuest(4812)
    if not q then
        return false, "quest 4812 did not accept: " .. tostring(acceptErr)
    end
    bot.drop.add("Broken Dream Catcher")
    local hunted, huntErr = Shared.huntMonster("graveyard",
        "Skeletal Warrior", "Broken Dream Catcher", 10,
        { timeout = false, temp = true, quest = q })
    if not hunted then
        return false, "Broken Dream Catcher hunt failed: " .. tostring(huntErr)
    end
    local turned, turnErr = Shared.turnIn(q,
        { choice = "Dark Aura Gem", register_rewards = true })
    if not turned then
        return false, "quest 4812 turn-in failed: " .. tostring(turnErr)
    end
    if not Shared.waitFor("Dark Aura Gem", 1, { timeout = 5000 }) then
        return false, "Dark Aura Gem did not arrive after quest 4812"
    end
    return true
end

local function ensureHollowbornPaladinHelmet()
    if owns("Hollowborn Paladin Helmet") then return true end
    say("Hollowborn Paladin Helmet (7558)")
    local ok, err = ensureHardcoreContract()
    if not ok then return false, err end
    ok, err = ensureHollowbornPaladin()
    if not ok then return false, err end
    if not ensureBagItem("Templar's Helm of Light", 1) then
        ok, err = ensureGold(20000)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(410, "necropolis",
            "Templar's Helm of Light")
        if not ok then
            return false, "Templar's Helm of Light buy failed: "
                .. tostring(err)
        end
    end
    if not ensureBagItem("Destiny Cloak", 1) then
        if not DoomwoodRep.main(6) then
            return false, "DoomWood rank 6 did not complete"
        end
        ok, err = ensureGold(5000)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(408, "necropolis", "Destiny Cloak")
        if not ok then
            return false, "Destiny Cloak buy failed: " .. tostring(err)
        end
    end
    ok, err = ensureDarkAuraGem()
    if not ok then return false, err end
    if not ensureBagItem("Shadow Dragon Soul", 1) then
        bot.drop.add("Shadow Dragon Soul")
        ok, err = Shared.huntMonster("necrocavern", "Shadow Dragon",
            "Shadow Dragon Soul", 1, { timeout = false })
        if not ok then
            return false, "Shadow Dragon Soul hunt failed: " .. tostring(err)
        end
    end
    ok, err = ensureHumanSouls(nil, 200)
    if not ok then return false, err end
    for _, need in ipairs({
        { "Hollowborn Paladin", 1 },
        { "Lae's Hardcore Contract", 1 },
        { "Templar's Helm of Light", 1 },
        { "Destiny Cloak", 1 },
        { "Dark Aura Gem", 1 },
        { "Shadow Dragon Soul", 1 },
        { "Human Soul", 200 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then
            return false, need[1] .. " not ready: " .. tostring(berr)
        end
    end
    local q, acceptErr = Shared.acceptQuest(7558)
    if not q then
        return false, "quest 7558 did not accept: " .. tostring(acceptErr)
    end
    bot.drop.add("Cryptkeeper Lich's Head")
    local hunted, huntErr = Shared.huntMonster("temple", "Cryptkeeper Lich",
        "Cryptkeeper Lich's Head", 1,
        { timeout = false, temp = true, quest = q })
    if not hunted then
        return false, "Cryptkeeper Lich's Head hunt failed: "
            .. tostring(huntErr)
    end
    ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then return false, "quest 7558 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor("Hollowborn Paladin Helmet", 1, { timeout = 5000 }) then
        return false, "Hollowborn Paladin Helmet did not arrive"
    end
    return true
end

local function ensureOmniArtifact()
    if owns("Omni Artifact") then return true end
    say("Omni Artifact (Artixpointe)")
    local steps = {
        { qid = 3800, map = "artixpointe", monster = "Corrupted Sushi Chef",
            temp = "Find Unholy Wasabi", reward = "Unholy Wasabi" },
        { qid = 3801, map = "artixpointe", send = 2911,
            temp = "Cysero's Doom Sock Found", reward = "Cysero's Doom Sock" },
        { qid = 3802, map = "battlefowl", monster = "Chickencow",
            temp = "Cursed Claw Found", reward = "Chickencow Claw" },
        { qid = 3803, map = "graveyard", monster = "Big Jack Sprat",
            temp = "Zorbak's Skull", reward = "Zorbak's Staff Skull" },
        { qid = 3804, map = "vendorbooths", monster = "Dragon Khan",
            temp = "Corrupt Scepter Found",
            reward = "Dragon Khan's Corrupt Scepter" },
        { qid = 3805, map = "undergroundlabb",
            monster = "Rabid Server Hamster", temp = "Cursed Power Button",
            reward = "Sir Ver's Broken Power Button" },
        { qid = 3806, map = "gravefang", monster = "Gravefang",
            temp = "Gravefang Defeated", reward = nil },
        { qid = 3807, map = "artixpointe", send = 2912,
            temp = "Hourglass Found",
            reward = "Death's Cursed Hourglass" },
    }
    for _, step in ipairs(steps) do
        local skip = false
        if step.reward then
            skip = owns(step.reward)
        else
            skip = bot.quest(step.qid).isCompleted()
        end
        if not skip then
            local q, acceptErr = Shared.acceptQuest(step.qid)
            if not q then
                return false, "quest " .. step.qid .. " did not accept: "
                    .. tostring(acceptErr)
            end
            local ok, err
            if step.monster then
                ok, err = Shared.huntMonster(step.map, step.monster,
                    step.temp, 1,
                    { timeout = false, temp = true, quest = q })
            else
                ok, err = Shared.collectMapItems(step.map,
                    { { item = step.temp, send = step.send, qty = 1 } },
                    { timeout = 30000 })
            end
            if not ok then
                return false, "quest " .. step.qid .. ": " .. tostring(err)
            end
            ok, err = Shared.turnIn(q, { register_rewards = true })
            if not ok then
                return false, "quest " .. step.qid .. " turn-in failed: "
                    .. tostring(err)
            end
            if step.reward
                and not Shared.waitFor(step.reward, 1, { timeout = 5000 }) then
                return false, step.reward .. " did not arrive after quest "
                    .. step.qid
            end
        end
    end
    for _, name in ipairs(ARTIX_PARTS) do
        local ok, err = ensureBagItem(name, 1)
        if not ok then return false, name .. ": " .. tostring(err) end
    end
    local ok, err = Shared.buyAndWait(1002, "artixpointe", "Omni Artifact")
    if not ok then return false, "Omni Artifact merge failed: " .. tostring(err) end
    return true
end

local function ensureAscendedLight()
    if owns("Ascended Light of Destiny") then return true end
    say("Ascended Light of Destiny (3767)")
    local ok, err = EternalDrakath.getOriginalDrakathArmor()
    if not ok then return false, "Original Drakath Armor: " .. tostring(err) end
    ok, err = ensureBagItem("Original Drakath Armor", 1)
    if not ok then return false, err end
    bot.drop.add("Ascended Light of Destiny")
    local towerOk, towerErr = TowerOfDoom.towerProgress(4)
    if not towerOk then
        return false, "Tower of Doom: " .. tostring(towerErr)
    end
    ok, err = Shared.cycleQuest(3767, "Ascended Light of Destiny", 1, nil,
        function()
            return Shared.huntMonster("towerofdoom4", "Dread Stranglerfish",
                "Holy Wasabi", 1,
                { timeout = false, temp = true, quest = bot.quest(3767) })
        end, { maxStalls = 40 })
    if not ok then return false, "quest 3767: " .. tostring(err) end
    return true
end

local function ensureDailySeal(item, questId, map, monster, needItem, chainQuest)
    if Shared.ensureBag(item, 1) then return true end
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. questId .. " did not load: " .. tostring(why)
    end
    if (q.isDailyComplete and q.isDailyComplete()) or q.isCompleted() then
        return false, "daily " .. questId
            .. " is already done today, rerun tomorrow"
    end
    if chainQuest then Shared.updateChain(chainQuest) end
    local accepted, acceptErr = q.accept()
    if not accepted then
        local text = tostring(acceptErr):lower()
        if q.status() == "completed"
            or text:find("already completed", 1, true)
            or text:find("today", 1, true)
            or text:find("tomorrow", 1, true)
            or text:find("once a day", 1, true)
            or text:find("daily", 1, true) then
            return false, "daily " .. questId
                .. " is not available now, rerun tomorrow"
        end
        return false, "daily " .. questId .. " did not accept: "
            .. tostring(acceptErr)
    end
    bot.drop.add(needItem)
    local ok, err = Shared.huntMonster(map, monster, needItem, 1,
        { quest = q, temp = true, timeout = false })
    if not ok then return false, item .. " hunt failed: " .. tostring(err) end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "daily " .. questId .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not Shared.waitFor(item, 1, { timeout = 5000 }) then
        return false, item .. " did not arrive after daily " .. questId
    end
    return true
end

local function ensureHollowbornShadowOfFate()
    if owns("Hollowborn Shadow of Fate") then return true end
    say("Hollowborn Shadow of Fate (7559)")
    local ok, err = ensureHardcoreContract()
    if not ok then return false, err end
    ok, err = ensureHollowbornPaladin()
    if not ok then return false, err end
    ok, err = ensureHollowbornPaladinHelmet()
    if not ok then return false, err end
    ok, err = ensureAscendedLight()
    if not ok then return false, err end
    ok, err = ensureDailySeal("Seal of Light", 3826, "alteonbattle",
        "ULTRA Alteon", "Alteon Defeated", 3824)
    if not ok then return false, err end
    ok, err = ensureDailySeal("Seal of Darkness", 3825, "sepulchurebattle",
        "ULTRA Sepulchure", "Sepulchure Defeated", 3824)
    if not ok then return false, err end
    ok, err = ensureUnidentified25()
    if not ok then return false, err end
    if not ensureBagItem("Undead Skull", 1) then
        bot.drop.add("Undead Skull")
        ok, err = Shared.huntMonster("artixpointe", "Skeletal Minion",
            "Undead Skull", 1, { timeout = false })
        if not ok then
            return false, "Undead Skull hunt failed: " .. tostring(err)
        end
    end
    ok, err = ensureOmniArtifact()
    if not ok then return false, err end
    ok, err = ensureHumanSouls(nil, 300)
    if not ok then return false, err end
    for _, need in ipairs({
        { "Hollowborn Paladin", 1 },
        { "Hollowborn Paladin Helmet", 1 },
        { "Lae's Hardcore Contract", 1 },
        { "Ascended Light of Destiny", 1 },
        { "Seal of Light", 1 },
        { "Seal of Darkness", 1 },
        { "Unidentified 25", 1 },
        { "Undead Skull", 1 },
        { "Omni Artifact", 1 },
        { "Human Soul", 300 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then
            return false, need[1] .. " not ready: " .. tostring(berr)
        end
    end
    local q, acceptErr = Shared.acceptQuest(7559)
    if not q then
        return false, "quest 7559 did not accept: " .. tostring(acceptErr)
    end
    ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then return false, "quest 7559 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor("Hollowborn Shadow of Fate", 1, { timeout = 5000 }) then
        return false, "Hollowborn Shadow of Fate did not arrive"
    end
    return true
end

local function ensureClassicHollowbornPaladinArmor()
    if owns("Classic Hollowborn Paladin Armor") then return true end
    say("Classic Hollowborn Paladin Armor (7560)")
    local ok, err = ensureHollowbornShadowOfFate()
    if not ok then return false, err end
    if not ensureBagItem("Shadow Seal", 1) then
        bot.drop.add("Shadow Seal")
        ok, err = Shared.huntMonster("shadowblast", "Carnage",
            "Shadow Seal", 1, { timeout = false })
        if not ok then return false, "Shadow Seal hunt failed: " .. tostring(err) end
    end
    ok, err = ensureHumanSouls(nil, 50)
    if not ok then return false, err end
    for _, need in ipairs({
        { "Hollowborn Shadow of Fate", 1 },
        { "Lae's Hardcore Contract", 1 },
        { "Shadow Seal", 1 },
        { "Human Soul", 50 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then
            return false, need[1] .. " not ready: " .. tostring(berr)
        end
    end
    local q, acceptErr = Shared.acceptQuest(7560)
    if not q then
        return false, "quest 7560 did not accept: " .. tostring(acceptErr)
    end
    ok, err = Shared.turnIn(q,
        { choice = "Classic Hollowborn Paladin Armor", register_rewards = true })
    if not ok then return false, "quest 7560 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor("Classic Hollowborn Paladin Armor", 1,
        { timeout = 5000 }) then
        return false, "Classic Hollowborn Paladin Armor did not arrive"
    end
    return true
end

----------------------------------------
-- Hollowborn DoomBlade (8413-8415)
----------------------------------------

local function ensureAdkIngredients(q)
    if not ensureBagItem("Empowered Essence", 10) then
        bot.drop.add("Empowered Essence")
        local ok, err = Shared.huntInCell("shadowrealmpast", "Enter", "Spawn",
            nil, "Empowered Essence", 10, { timeout = false, quest = q })
        if not ok then
            return false, "Empowered Essence hunt failed: " .. tostring(err)
        end
    end
    if not ensureBagItem("Shadowscythe Venom Head", 1) then
        local ok, err = ensureGold(100000)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(89, "shadowfall",
            "Shadowscythe Venom Head")
        if not ok then
            return false, "Shadowscythe Venom Head buy failed: "
                .. tostring(err)
        end
    end
    if not ensureBagItem("Shadowworn", 1) then
        bot.drop.add("Shadowworn")
        local ok, err = Shared.huntMonster("shadowrealmpast", "Shadow Lord",
            "Shadowworn", 1, { timeout = false, quest = q })
        if not ok then return false, "Shadowworn hunt failed: " .. tostring(err) end
    end
    if not ensureBagItem("Hollow Soul", 10) then
        bot.drop.add("Hollow Soul")
        local ok, err = Shared.huntInCell("shadowrealm", "r9", "Left", nil,
            "Hollow Soul", 10, { timeout = false, quest = q })
        if not ok then return false, "Hollow Soul hunt failed: " .. tostring(err) end
    end
    return true
end

local function ensureDarkFragments(quant)
    if ensureBagItem("Dark Fragment", quant) then return true end
    say("Dark Fragment " .. bot.inventory.count("Dark Fragment")
        .. "/" .. quant .. " (8413)")
    bot.drop.add("Dark Fragment")
    local stalls = 0
    while bot.inventory.count("Dark Fragment") < quant do
        local q, acceptErr = Shared.acceptQuest(8413)
        if not q then
            return false, "quest 8413 did not accept: " .. tostring(acceptErr)
        end
        local ok, err = ensureAdkIngredients(q)
        if not ok then return false, err end
        local before = bot.inventory.count("Dark Fragment")
        local choice = q.rewardChoice()
        local turned, turnErr = Shared.turnIn(q, { choice = choice,
            register_rewards = false, wait_rewards = false })
        if not turned then
            return false, "quest 8413 turn-in failed: " .. tostring(turnErr)
        end
        if Shared.waitFor("Dark Fragment", before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 5 then
                return false, "Dark Fragment did not arrive after quest 8413"
            end
        end
        say("Dark Fragment " .. bot.inventory.count("Dark Fragment")
            .. "/" .. quant)
    end
    return true
end

local function ensureDoomFragments(quant)
    if ensureBagItem("Doom Fragment", quant) then return true end
    say("Doom Fragment " .. bot.inventory.count("Doom Fragment")
        .. "/" .. quant .. " (8414)")
    bot.drop.add("Doom Fragment")
    local stalls = 0
    while bot.inventory.count("Doom Fragment") < quant do
        local q, acceptErr = Shared.acceptQuest(8414)
        if not q then
            return false, "quest 8414 did not accept: " .. tostring(acceptErr)
        end
        local ok, err = ensureBagItem("Dark Fragment", 5)
        if not ok then return false, "Dark Fragment: " .. tostring(err) end
        ok, err = ensureBagItem("Doomatter", 10)
        if not ok then return false, "Doomatter: " .. tostring(err) end
        if not ensureBagItem("Ingredients?", 10) then
            local entered, enterErr = DoomVault.enterCell("r5")
            if not entered then
                return false, "doomvault r5: " .. tostring(enterErr)
            end
            bot.drop.add("Ingredients?")
            bot.combat.rules("Binky", "rules.binky")
            local hunted, huntErr = Shared.huntInCell("doomvault", "r5",
                "Left", "Binky", "Ingredients?", 10,
                { timeout = false, quest = q })
            if not hunted then
                return false, "Ingredients? hunt failed: " .. tostring(huntErr)
            end
        end
        if not ensureBagItem("Worshipper of Doom", 1) then
            bot.drop.add("Worshipper of Doom")
            local hunted, huntErr = Shared.huntMonster("lumafortress",
                "Corrupted Luma", "Worshipper of Doom", 1,
                { timeout = false, quest = q })
            if not hunted then
                return false, "Worshipper of Doom hunt failed: "
                    .. tostring(huntErr)
            end
        end
        if not ensureBagItem("Shadow DoomReaver", 1) then
            bot.drop.add("Shadow DoomReaver")
            local hunted, huntErr = Shared.huntMonster("shadowrealmpast",
                "Shadow Lord", "Shadow DoomReaver", 1,
                { timeout = false, quest = q })
            if not hunted then
                return false, "Shadow DoomReaver hunt failed: "
                    .. tostring(huntErr)
            end
        end
        local before = bot.inventory.count("Doom Fragment")
        local turned, turnErr = Shared.turnIn(q,
            { register_rewards = false, wait_rewards = false })
        if not turned then
            return false, "quest 8414 turn-in failed: " .. tostring(turnErr)
        end
        if Shared.waitFor("Doom Fragment", before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                return false, "Doom Fragment did not arrive after quest 8414"
            end
        end
        say("Doom Fragment " .. bot.inventory.count("Doom Fragment")
            .. "/" .. quant)
    end
    return true
end

local function ensureHollowbornDoomBlade()
    if owns(DOOMBLADE_ID) or owns("Hollowborn DoomBlade") then return true end
    say("Hollowborn DoomBlade (8415)")
    local ok, err = ensureHardcoreContract()
    if not ok then return false, err end
    ok, err = pcallMain("DoomVault story", function()
        return DoomVaultB.main()
    end)
    if not ok then return false, err end
    if not EvilRep.main(10) then
        return false, "Evil rank 10 did not complete"
    end
    ok, err = ensureBagItem("Lae's Hardcore Contract", 1)
    if not ok then return false, err end
    ok, err = ensureDarkFragments(45)
    if not ok then return false, err end
    if not ensureBagItem("Doomatter", 50) then
        ok, err = ensureTercess()
        if not ok then return false, err end
        ok, err = ensureGold(1500000)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(1951, "tercessuinotlim",
            "Receipt of Swindle", 5)
        if not ok then
            return false, "Receipt of Swindle buy failed: " .. tostring(err)
        end
        ok, err = ensureBagItem("Receipt of Swindle", 5)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(1951, "tercessuinotlim", "Doomatter", 50)
        if not ok then return false, "Doomatter merge failed: " .. tostring(err) end
    end
    ok, err = ensureDoomFragments(5)
    if not ok then return false, err end
    if not ensureBagItem("Royal ShadowScythe Blade", 1) then
        ok, err = ensureGold(1000000)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(1639, "shadowfall",
            "Royal ShadowScythe Blade")
        if not ok then
            return false, "Royal ShadowScythe Blade buy failed: "
                .. tostring(err)
        end
    end
    if not ensureBagItem("Weapon Imprint", 1) then
        bot.drop.add("Weapon Imprint")
        ok, err = Shared.huntInCell("doomvaultb", "r26", "Left",
            "Undead Raxgore", "Weapon Imprint", 1, { timeout = false })
        if not ok then
            return false, "Weapon Imprint hunt failed: " .. tostring(err)
        end
    end
    ok, err = ensureUnidentified25()
    if not ok then return false, err end
    if not ensureBagItem("(Necro) Scroll of Dark Arts", 1) then
        bot.drop.add("(Necro) Scroll of Dark Arts")
        ok, err = Shared.huntMonster("epicvordred", "Ultra Vordred",
            "(Necro) Scroll of Dark Arts", 1, { timeout = false })
        if not ok then
            return false, "(Necro) Scroll of Dark Arts hunt failed: "
                .. tostring(err)
        end
    end
    for _, need in ipairs({
        { "Lae's Hardcore Contract", 1 },
        { "Royal ShadowScythe Blade", 1 },
        { "Weapon Imprint", 1 },
        { "Unidentified 25", 1 },
        { "Dark Fragment", 20 },
        { "Doom Fragment", 5 },
        { "(Necro) Scroll of Dark Arts", 1 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then
            return false, need[1] .. " not ready: " .. tostring(berr)
        end
    end
    local q, acceptErr = Shared.acceptQuest(8415)
    if not q then
        return false, "quest 8415 did not accept: " .. tostring(acceptErr)
    end
    ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then return false, "quest 8415 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor(DOOMBLADE_ID, 1, { timeout = 5000 }) then
        return false, "Hollowborn DoomBlade did not arrive"
    end
    return true
end

----------------------------------------
-- Purified Undead Dragon Essence (7655)
----------------------------------------

local function ensureOverwhelmedAxe()
    if owns("Overwhelmed Axe") then return true end
    say("Overwhelmed Axe")
    local ok, err = ensureBlindingLight()
    if not ok then return false, err end
    if not Shared.ensureBag("Spirit Orb", 250) then
        local sok, serr = SpiritOrb.farm(250)
        if not sok then return false, "Spirit Orb: " .. tostring(serr) end
        ok, err = Shared.ensureBag("Spirit Orb", 250)
        if not ok then return false, "Spirit Orb: " .. tostring(err) end
    end
    if not Shared.ensureBag("Loyal Spirit Orb", 100) then
        ok, err = BlindingLight.loyalSpiritOrb(100)
        if not ok then return false, "Loyal Spirit Orb: " .. tostring(err) end
        ok, err = Shared.ensureBag("Loyal Spirit Orb", 100)
        if not ok then return false, "Loyal Spirit Orb: " .. tostring(err) end
    end
    if not Shared.ensureBag("Brilliant Aura", 10) then
        ok, err = BlindingLight.brilliantAura(10)
        if not ok then return false, "Brilliant Aura: " .. tostring(err) end
        ok, err = Shared.ensureBag("Brilliant Aura", 10)
        if not ok then return false, "Brilliant Aura: " .. tostring(err) end
    end
    if not Shared.ensureBag("Blinding Aura", 1) then
        ok, err = ensureBlindingAura(1)
        if not ok then return false, err end
        ok, err = Shared.ensureBag("Blinding Aura", 1)
        if not ok then return false, "Blinding Aura: " .. tostring(err) end
    end
    for _, need in ipairs({
        { "Spirit Orb", 250 },
        { "Loyal Spirit Orb", 100 },
        { "Brilliant Aura", 10 },
        { "Blinding Aura", 1 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then return false, need[1] .. ": " .. tostring(berr) end
    end
    ok, err = Shared.buyAndWait(1902, "techfortress", "Overwhelmed Axe", 1,
        { shopItemId = 7588 })
    if not ok then
        return false, "Overwhelmed Axe merge failed: " .. tostring(err)
    end
    return true
end

local function ensurePurifiedEssences(quant)
    quant = quant or 1
    if Shared.ensureBag("Purified Undead Dragon Essence", quant) then
        return true
    end
    say("Purified Undead Dragon Essence (7655 x" .. quant .. ")")
    local ok, err = ensureBlindingLight()
    if not ok then return false, err end
    ok, err = ensureOverwhelmedAxe()
    if not ok then return false, err end
    ok, err = ensureBagItem("Blinding Light of Destiny", 1)
    if not ok then return false, err end
    ok, err = ensureBagItem("Overwhelmed Axe", 1)
    if not ok then return false, err end
    ok, err = Shared.cycleQuest(7655, "Purified Undead Dragon Essence",
        quant, nil, function()
            local q = bot.quest(7655)
            if bot.inventory.count("Purification Orb") < 10 then
                Shared.withdrawBank("Purification Orb")
                bot.drop.add("Purification Orb")
                local hunted, huntErr = Shared.huntInCell("doomwood",
                    "r10", "Right", "Undead Paladin", "Purification Orb",
                    10, { timeout = false, quest = q })
                if not hunted then
                    return false, "Purification Orb: " .. tostring(huntErr)
                end
            end
            if bot.inventory.count("Rainbow Moonstone") < 5 then
                local got, gErr = Cragglerock.farmGem("Rainbow Moonstone", 5)
                if not got then
                    return false, "Rainbow Moonstone: " .. tostring(gErr)
                end
            end
            if bot.inventory.count("Desolich's Dark Horn") < 3 then
                Shared.withdrawBank("Desolich's Dark Horn")
                bot.drop.add("Desolich's Dark Horn")
                local hunted, huntErr = Shared.huntInCell("desolich",
                    "r3", "Left", "Desolich", "Desolich's Dark Horn",
                    3, { timeout = false, quest = q })
                if not hunted then
                    return false, "Desolich's Dark Horn: "
                        .. tostring(huntErr)
                end
            end
            return true
        end)
    if not ok then return false, "quest 7655: " .. tostring(err) end
    return true
end

----------------------------------------
-- Void Beetle Warlord (Temple Siege)
----------------------------------------

local function ensureShadowExtract(quant)
    local ok, err = Shared.cycleQuest(9068, "Shadow Extract", quant, nil,
        function()
            local q = bot.quest(9068)
            local hunted, huntErr = Shared.huntMonster("templesiege",
                "Doomed Oblivion", "Oblivion's Gem", 1,
                { timeout = false, temp = true, quest = q })
            if not hunted then
                return false, "Oblivion's Gem: " .. tostring(huntErr)
            end
            hunted, huntErr = Shared.huntMonster("templesiege",
                "Doomed Beast", "Dark Remnants", 7,
                { timeout = false, temp = true, quest = q })
            if not hunted then
                return false, "Dark Remnants: " .. tostring(huntErr)
            end
            hunted, huntErr = Shared.huntMonster("templesiege",
                "Overdriven Paladin", "Paladin Armament", 7,
                { timeout = false, temp = true, quest = q })
            if not hunted then
                return false, "Paladin Armament: " .. tostring(huntErr)
            end
            return true
        end)
    if not ok then return false, "Shadow Extract: " .. tostring(err) end
    return true
end

local function ensureBeetleExp()
    if bot.inventory.count("Beetle EXP") >= 8 then return true end
    say("Beetle EXP (9076 x8)")
    bot.drop.add("Beetle EXP")
    if not ensureBagItem("Essence of Nulgath", 80) then
        local ok, err = Supplies.ensureMaterial("Essence of Nulgath", 80)
        if not ok then return false, "Essence of Nulgath: " .. tostring(err) end
    end
    if not ensureBagItem("Fresh Soul", 80) then
        local ok, err = Shared.cycleQuest(7293, "Fresh Soul", 80, nil,
            function()
                return Shared.huntMonster("citadel", "Inquisitor Guard",
                    "Fresh Soul?", 10,
                    { timeout = false, quest = bot.quest(7293) })
            end)
        if not ok then return false, "Fresh Soul: " .. tostring(err) end
    end
    local ok, err = ensureBagItem("Beetle General Pet", 1)
    if not ok then return false, "Beetle General Pet: " .. tostring(err) end
    local stalls = 0
    while bot.inventory.count("Beetle EXP") < 8 do
        ok, err = ensureBagItem("Essence of Nulgath", 10)
        if not ok then return false, "Essence of Nulgath: " .. tostring(err) end
        ok, err = ensureBagItem("Fresh Soul", 10)
        if not ok then return false, "Fresh Soul: " .. tostring(err) end
        if not ensureBagItem("Red Ant Pet", 1) then
            bot.drop.add("Red Ant Pet")
            local hunted, huntErr = Shared.huntMonster("giant", "Red Ant",
                "Red Ant Pet", 1, { timeout = false })
            if not hunted then
                return false, "Red Ant Pet hunt failed: " .. tostring(huntErr)
            end
        end
        local q, acceptErr = Shared.acceptQuest(9076)
        if not q then
            return false, "quest 9076 did not accept: " .. tostring(acceptErr)
        end
        local before = bot.inventory.count("Beetle EXP")
        local choice = q.rewardChoice()
        local turned, turnErr = Shared.turnIn(q, { choice = choice,
            register_rewards = false, wait_rewards = false })
        if not turned then
            return false, "quest 9076 turn-in failed: " .. tostring(turnErr)
        end
        if Shared.waitFor("Beetle EXP", before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                return false, "Beetle EXP did not arrive after quest 9076"
            end
        end
    end
    return true
end

local function ensureBeetleWarlordPet()
    if owns("Beetle Warlord Pet") then return true end
    say("Beetle Warlord Pet (9077)")
    local ok, err = ensureBeetleExp()
    if not ok then return false, err end
    if not ensureBagItem("Unmoulded Fiend Essence", 1) then
        ok, err = ensureTercess()
        if not ok then return false, err end
        ok, err = ensureGold(15000000)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(1951, "tercessuinotlim",
            "Unmoulded Fiend Essence")
        if not ok then
            return false, "Unmoulded Fiend Essence buy failed: "
                .. tostring(err)
        end
    end
    for _, need in ipairs({
        { "Beetle General Pet", 1 },
        { "Beetle EXP", 8 },
        { "Unmoulded Fiend Essence", 1 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then
            return false, need[1] .. " not ready: " .. tostring(berr)
        end
    end
    local q, acceptErr = Shared.acceptQuest(9077)
    if not q then
        return false, "quest 9077 did not accept: " .. tostring(acceptErr)
    end
    ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then return false, "quest 9077 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor("Beetle Warlord Pet", 1, { timeout = 5000 }) then
        return false, "Beetle Warlord Pet did not arrive"
    end
    return true
end

local function ensureVoidBeetleWarlordReward()
    if owns("Void Beetle Warlord") then return true end
    local ok, err = ensureBeetleWarlordPet()
    if not ok then return false, err end
    if not ensureBagItem("Totem of Nulgath", 1) then
        local fok, ferr = TotemOfNulgath.farm(1)
        if not fok then return false, "Totem of Nulgath: " .. tostring(ferr) end
    end
    if not ensureBagItem("Baby Chaos Dragon", 1) then
        bot.drop.add("Baby Chaos Dragon")
        ok, err = Shared.huntMonster("dragonchallenge", "Chaos Dragon",
            "Baby Chaos Dragon", 1, { timeout = false })
        if not ok then
            return false, "Baby Chaos Dragon hunt failed: " .. tostring(err)
        end
    end
    if not ensureBagItem("Reaper's Soul", 1) then
        bot.drop.add("Reaper's Soul")
        ok, err = Shared.huntMonster("thevoid", "Reaper",
            "Reaper's Soul", 1, { timeout = false })
        if not ok then
            return false, "Reaper's Soul hunt failed: " .. tostring(err)
        end
    end
    for _, need in ipairs({
        { "Beetle Warlord Pet", 1 },
        { "Totem of Nulgath", 1 },
        { "Baby Chaos Dragon", 1 },
        { "Reaper's Soul", 1 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then
            return false, need[1] .. " not ready: " .. tostring(berr)
        end
    end
    local q, acceptErr = Shared.acceptQuest(9078)
    if not q then
        return false, "quest 9078 did not accept: " .. tostring(acceptErr)
    end
    ok, err = Shared.turnIn(q,
        { choice = "Void Beetle Warlord", register_rewards = true })
    if not ok then return false, "quest 9078 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor("Void Beetle Warlord", 1, { timeout = 5000 }) then
        return false, "Void Beetle Warlord did not arrive"
    end
    return true
end

local function ensureVoidBeetleWarlord()
    if owns("Void Beetle Warlord") then return true end
    say("Void Beetle Warlord (Temple Siege)")
    if not seasonalActive("templesiege") then
        return false, "Void Beetle Warlord is from the Nulgath birthday"
            .. " Temple Siege event, which is not active now"
    end
    local ok, err = pcallMain("Temple Siege story", function()
        return TempleSiege.main()
    end)
    if not ok then return false, err end
    if not owns("Beetle General Pet") then
        say("Beetle General Pet")
        ok, err = ensureTercess()
        if not ok then return false, err end
        ok, err = ensureNationMaterials({
            { "Gem of Nulgath", 150 },
            { "Tainted Gem", 500 },
            { "Dark Crystal Shard", 250 },
            { "Diamond of Nulgath", 750 },
            { "Blood Gem of the Archfiend", 75 },
        })
        if not ok then return false, err end
        if not ensureBagItem("Unidentified 13", 13) then
            local uok, uerr = Uni13.farmUni13(13)
            if not uok then
                return false, "Unidentified 13: " .. tostring(uerr)
            end
        end
        ok, err = ensureShadowExtract(30)
        if not ok then return false, err end
        for _, need in ipairs({
            { "Gem of Nulgath", 150 },
            { "Shadow Extract", 30 },
            { "Unidentified 13", 13 },
            { "Tainted Gem", 500 },
            { "Dark Crystal Shard", 250 },
            { "Diamond of Nulgath", 750 },
            { "Blood Gem of the Archfiend", 75 },
        }) do
            local bok, berr = ensureBagItem(need[1], need[2])
            if not bok then
                return false, need[1] .. " not in bag: " .. tostring(berr)
            end
        end
        ok, err = Shared.buyAndWait(2227, "templesiege", "Beetle General Pet")
        if not ok then
            return false, "Beetle General Pet merge failed: " .. tostring(err)
        end
        if not Shared.waitFor("Beetle General Pet", 1, { timeout = 5000 }) then
            return false, "Beetle General Pet did not arrive"
        end
    end
    ok, err = ensureVoidBeetleWarlordReward()
    if not ok then return false, err end
    return true
end

----------------------------------------
-- Accept armors
----------------------------------------

local function ensureEmpoweredDrakathArmor()
    if owns("Empowered Drakath Armor") then return true end
    say("Empowered Drakath Armor")
    local ok, err = EternalDrakath.getDrakathArmor()
    if not ok then return false, "Drakath Armor: " .. tostring(err) end
    if not ensureBagItem("Champion Drakath Insignia", 5) then
        say("Champion Drakath (8300)")
        ok, err = pcallMain("Champion Drakath", function()
            return ChampionDrakath.main()
        end)
        if not ok then return false, err end
    end
    ok, err = ensureBagItem("Champion Drakath Insignia", 5)
    if not ok then
        return false, "Champion Drakath Insignia: " .. tostring(err)
    end
    if not ChaosMilitia.main(10) then
        return false, "Chaos Militia rank 10 did not complete"
    end
    ok, err = ensureBagItem("Drakath Armor", 1)
    if not ok then return false, "Drakath Armor: " .. tostring(err) end
    ok, err = Shared.buyAndWait(2055, "championdrakath",
        "Empowered Drakath Armor")
    if not ok then
        return false, "Empowered Drakath Armor merge failed: " .. tostring(err)
    end
    return true
end

local function runWithGold(label, fn, goldTarget)
    local ok, err = fn()
    if ok then return true end
    if not tostring(err):lower():find("gold", 1, true) then
        return false, label .. ": " .. tostring(err)
    end
    say("farming gold for " .. label .. " (" .. tostring(err) .. ")")
    local gok, gerr = ensureGold(goldTarget)
    if not gok then return false, gerr end
    ok, err = fn()
    if not ok then return false, label .. ": " .. tostring(err) end
    return true
end

local function ensureFireChampionArmor()
    if owns("Fire Champion's Armor") then return true end
    say("Fire Champion's Armor")
    return runWithGold("Fire Champion's Armor", function()
        return FireChampionsArmor.getFireChampionsArmor()
    end, 26000000)
end

local function ensureAwescended()
    if owns("Awescended") then return true end
    say("Awescended")
    local ok, err = Awescended.getAwescended()
    if not ok then return false, "Awescended: " .. tostring(err) end
    return true
end

local function ensureMalgorArmor()
    if owns("Malgor the ShadowLord") then return true end
    say("Malgor the ShadowLord")
    return runWithGold("Malgor's Armor Set", function()
        return MalgorsArmorSet.getSet()
    end, 15000000)
end

----------------------------------------
-- Goddess Of War merge chain
----------------------------------------

local function ensureWarBladeCourage()
    if owns("War Blade of Courage") then return true end
    say("War Blade of Courage")
    local ok, err = ensureBagItem(INSIGNIA, 7)
    if not ok then return false, "Malgor Insignia: " .. tostring(err) end
    ok, err = ManaCradle.farmIngredient("Acquiescence", 10)
    if not ok then return false, "Acquiescence: " .. tostring(err) end
    if not Shared.ensureBag("Brilliant Aura", 50) then
        ok, err = BlindingLight.brilliantAura(50)
        if not ok then return false, "Brilliant Aura: " .. tostring(err) end
    end
    if not Shared.ensureBag("Blinding Aura", 1) then
        ok, err = ensureBlindingAura(1)
        if not ok then return false, err end
    end
    for _, need in ipairs({
        { INSIGNIA, 7 },
        { "Acquiescence", 10 },
        { "Brilliant Aura", 50 },
        { "Blinding Aura", 1 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then return false, need[1] .. ": " .. tostring(berr) end
    end
    ok, err = Shared.buyAndWait(ULTRA_SHOP, ULTRA_MAP, "War Blade of Courage")
    if not ok then return false, "War Blade of Courage merge failed: " .. tostring(err) end
    return true
end

local function ensureDragonslayerRank()
    if not bot.inventory.owns("Dragonslayer") then
        if not BaseDragonslayer.main() then
            return false, "Dragonslayer unlock failed"
        end
    end
    if bot.inventory.count("Dragonslayer") >= RANK_10_CP then
        return true
    end
    local ok, err = RankUp.rankUpClass("Dragonslayer", { label = LABEL })
    if not ok then return false, "Dragonslayer rank-up failed: " .. tostring(err) end
    return true
end

local function ensureWarBladePower()
    if owns("War Blade of Power") then return true end
    say("War Blade of Power")
    local ok, err = ensureBagItem(INSIGNIA, 7)
    if not ok then return false, "Malgor Insignia: " .. tostring(err) end
    ok, err = ManaCradle.farmIngredient("Acquiescence", 10)
    if not ok then return false, "Acquiescence: " .. tostring(err) end
    ok, err = ensureDragonslayerRank()
    if not ok then return false, err end
    if not DragonslayerGeneral.ensureScales(250) then
        return false, "Enchanted Scale farm failed"
    end
    if not ensureBagItem(DRAGON_SCALE_ID, 30) then
        bot.drop.add(DRAGON_SCALE_ID)
        ok, err = Shared.huntInCell("lair", "Hole", "Center", nil,
            DRAGON_SCALE_ID, 30, { timeout = false })
        if not ok then return false, "Dragon Scale hunt failed: " .. tostring(err) end
    end
    for _, need in ipairs({
        { INSIGNIA, 7 },
        { "Acquiescence", 10 },
        { "Enchanted Scale", 250 },
        { DRAGON_SCALE_ID, 30 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then return false, tostring(need[1]) .. ": " .. tostring(berr) end
    end
    ok, err = Shared.buyAndWait(ULTRA_SHOP, ULTRA_MAP, "War Blade of Power")
    if not ok then return false, "War Blade of Power merge failed: " .. tostring(err) end
    return true
end

local function ensureWarBladeSpeed()
    if owns("War Blade of Speed") then return true end
    say("War Blade of Speed")
    local ok, err = ensureBagItem(INSIGNIA, 7)
    if not ok then return false, "Malgor Insignia: " .. tostring(err) end
    ok, err = ManaCradle.farmIngredient("Acquiescence", 10)
    if not ok then return false, "Acquiescence: " .. tostring(err) end
    if not ensureBagItem("Ultimate Darkness Gem", 75) then
        bot.drop.add("Ultimate Darkness Gem")
        ok, err = Shared.huntMonster("shadowfallwar", "Skeletal Fire Mage",
            "Ultimate Darkness Gem", 75, { timeout = false })
        if not ok then
            return false, "Ultimate Darkness Gem hunt failed: " .. tostring(err)
        end
    end
    if not ensureBagItem("Death's Oversight", 5) then
        Shared.updateChain(3799)
        bot.drop.add("Death's Oversight")
        ok, err = Shared.huntInCell("shadowattack", "Boss", "Left", "Death",
            "Death's Oversight", 5, { timeout = false })
        if not ok then
            return false, "Death's Oversight hunt failed: " .. tostring(err)
        end
    end
    for _, need in ipairs({
        { INSIGNIA, 7 },
        { "Acquiescence", 10 },
        { "Ultimate Darkness Gem", 75 },
        { "Death's Oversight", 5 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then return false, need[1] .. ": " .. tostring(berr) end
    end
    ok, err = Shared.buyAndWait(ULTRA_SHOP, ULTRA_MAP, "War Blade of Speed")
    if not ok then return false, "War Blade of Speed merge failed: " .. tostring(err) end
    return true
end

local function ensureWarBladeStrength()
    if owns("War Blade of Strength") then return true end
    say("War Blade of Strength")
    local ok, err = ensureBagItem(INSIGNIA, 7)
    if not ok then return false, "Malgor Insignia: " .. tostring(err) end
    ok, err = ManaCradle.farmIngredient("Acquiescence", 10)
    if not ok then return false, "Acquiescence: " .. tostring(err) end
    ok, err = ManaCradle.farmIngredient("Elemental Core", 25)
    if not ok then return false, "Elemental Core: " .. tostring(err) end
    ok, err = FireAvatar.farmFavor(25)
    if not ok then return false, "Fire Avatar's Favor: " .. tostring(err) end
    for _, need in ipairs({
        { INSIGNIA, 7 },
        { "Acquiescence", 10 },
        { "Elemental Core", 25 },
        { "Fire Avatar's Favor", 25 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then return false, need[1] .. ": " .. tostring(berr) end
    end
    ok, err = Shared.buyAndWait(ULTRA_SHOP, ULTRA_MAP, "War Blade of Strength")
    if not ok then return false, "War Blade of Strength merge failed: " .. tostring(err) end
    return true
end

local lagunaDone = false

local function ensureLagunaBeach()
    if lagunaDone then return true end
    local ok, err = pcallMain("Laguna Beach story", function()
        return LagunaBeach.main()
    end)
    if not ok then return false, err end
    lagunaDone = true
    return true
end

local function ensureWarBladeWisdom()
    if owns("War Blade of Wisdom") then return true end
    say("War Blade of Wisdom")
    local ok, err = ensureBagItem(INSIGNIA, 7)
    if not ok then return false, "Malgor Insignia: " .. tostring(err) end
    ok, err = ManaCradle.farmIngredient("Acquiescence", 10)
    if not ok then return false, "Acquiescence: " .. tostring(err) end
    ok, err = ensureLagunaBeach()
    if not ok then return false, err end
    if not ensureBagItem("Fragment of the Queen", 13) then
        Shared.updateChain(8094)
        bot.drop.add("Fragment of the Queen")
        ok, err = Shared.huntMonster("transformation", "Queen of Monsters",
            "Fragment of the Queen", 13, { timeout = false })
        if not ok then
            return false, "Fragment of the Queen hunt failed: " .. tostring(err)
        end
    end
    if not Shared.ensureBag("ShadowChaos Mote", 250) then
        ok, err = Shared.cycleQuest(7700, "ShadowChaos Mote", 250, nil,
            function()
                return Shared.huntMonster("lagunabeach", "Flying Fisheye",
                    "Chaos-ShadowFlame Sample", 15,
                    { timeout = false, temp = true, quest = bot.quest(7700) })
            end, { maxStalls = 40 })
        if not ok then
            return false, "ShadowChaos Mote: " .. tostring(err)
        end
    end
    for _, need in ipairs({
        { INSIGNIA, 7 },
        { "Acquiescence", 10 },
        { "Fragment of the Queen", 13 },
        { "ShadowChaos Mote", 250 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then return false, need[1] .. ": " .. tostring(berr) end
    end
    ok, err = Shared.buyAndWait(ULTRA_SHOP, ULTRA_MAP, "War Blade of Wisdom")
    if not ok then return false, "War Blade of Wisdom merge failed: " .. tostring(err) end
    return true
end

local function ensureGoddessOfWarCloak()
    if owns(CLOAK) then return true end
    say("Goddess of War Cloak")
    local ok, err = ensureBagItem(INSIGNIA, 10)
    if not ok then return false, "Malgor Insignia: " .. tostring(err) end
    ok, err = ManaCradle.farmIngredient("Acquiescence", 10)
    if not ok then return false, "Acquiescence: " .. tostring(err) end
    ok, err = ensureBagItem("Acquiescence", 10)
    if not ok then return false, "Acquiescence: " .. tostring(err) end
    ok, err = Shared.buyAndWait(ULTRA_SHOP, ULTRA_MAP, CLOAK)
    if not ok then return false, CLOAK .. " merge failed: " .. tostring(err) end
    return true
end

local function ensureGoddessOfWarBlades()
    if owns(BLADES) then return true end
    say("Goddess Of War Blades")
    local builders = {
        ensureWarBladeCourage,
        ensureWarBladePower,
        ensureWarBladeSpeed,
        ensureWarBladeStrength,
        ensureWarBladeWisdom,
    }
    for _, build in ipairs(builders) do
        local ok, err = build()
        if not ok then return false, err end
    end
    for _, blade in ipairs(WAR_BLADES) do
        local ok, err = ensureBagItem(blade, 1)
        if not ok then return false, blade .. ": " .. tostring(err) end
    end
    local ok, err = Shared.buyAndWait(ULTRA_SHOP, ULTRA_MAP, BLADES)
    if not ok then return false, BLADES .. " merge failed: " .. tostring(err) end
    return true
end

local function ensurePrestigeCloak()
    if owns(PRESTIGE) then return true end
    say("Goddess Of War Prestige Cloak")
    local ok, err = ensureGoddessOfWarBlades()
    if not ok then return false, err end
    ok, err = ensureGoddessOfWarCloak()
    if not ok then return false, err end
    ok, err = ensureBagItem(BLADES, 1)
    if not ok then return false, BLADES .. ": " .. tostring(err) end
    ok, err = ensureBagItem(CLOAK, 1)
    if not ok then return false, CLOAK .. ": " .. tostring(err) end
    ok, err = Shared.buyAndWait(ULTRA_SHOP, ULTRA_MAP, PRESTIGE)
    if not ok then return false, PRESTIGE .. " merge failed: " .. tostring(err) end
    return true
end

local function ensureIceShards(quant)
    if Shared.ensureBag(ICE_SHARD_ID, quant) then return true end
    say("Ice Shard " .. bot.inventory.count(ICE_SHARD_ID) .. "/" .. quant
        .. " (6311)")
    local ok, err = Shared.cycleQuest(6311, ICE_SHARD_ID, quant, nil,
        function()
            return Shared.huntInCell("northmountain", "r7", "Left", "Izotz",
                "Ice Crystal", 1,
                { timeout = false, temp = true, quest = bot.quest(6311) })
        end)
    if not ok then return false, "Ice Shard: " .. tostring(err) end
    return true
end

local function ensureGoddessOfWar()
    if owns(GODDESS) then return true end
    say("Goddess Of War merge")
    local ok, err = ensurePurifiedEssences(3)
    if not ok then return false, err end
    ok, err = ensureIceShards(50)
    if not ok then return false, err end
    if not owns("Dragon's Tear") then
        ok, err = ManaCradle.buy("Dragon's Tear", 1)
        if not ok then
            return false, "Dragon's Tear merge failed: " .. tostring(err)
        end
    end
    ok, err = ensureHollowbornDoomBlade()
    if not ok then return false, err end
    ok, err = ensurePrestigeCloak()
    if not ok then return false, err end
    for _, need in ipairs({
        { "Purified Undead Dragon Essence", 3 },
        { ICE_SHARD_ID, 50 },
        { DOOMBLADE_ID, 1 },
        { PRESTIGE, 1 },
        { "Dragon's Tear", 1 },
    }) do
        local bok, berr = ensureBagItem(need[1], need[2])
        if not bok then
            return false, tostring(need[1]) .. ": " .. tostring(berr)
        end
    end
    ok, err = Shared.buyAndWait(ULTRA_SHOP, ULTRA_MAP, GODDESS)
    if not ok then return false, GODDESS .. " merge failed: " .. tostring(err) end
    return true
end

----------------------------------------
-- Entry
----------------------------------------

local function finishQuest()
    say("The Goddess of War (9184)")
    for _, item in ipairs(ACCEPT_ARMORS) do
        local ok, err = ensureBagItem(item, 1)
        if not ok then return false, item .. " not ready: " .. tostring(err) end
    end
    local ok, err = ensureBagItem(GODDESS, 1)
    if not ok then return false, GODDESS .. ": " .. tostring(err) end
    ok, err = ensureBagItem(INSIGNIA, 5)
    if not ok then return false, INSIGNIA .. ": " .. tostring(err) end
    local q, acceptErr = Shared.acceptQuest(9184)
    if not q then
        return false, "quest 9184 did not accept: " .. tostring(acceptErr)
    end
    ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then return false, "quest 9184 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor(RGOW, 1, { timeout = 5000 }) then
        return false, RGOW .. " did not arrive after quest 9184"
    end
    return true
end

function M.getRGOW()
    if owns(RGOW) then
        say("already owned")
        return true
    end
    local ok, err = checkMalgorInsignias()
    if not ok then return false, err end
    if not Leveling.farm(100) then
        return false, "level 100 did not complete"
    end
    ok, err = pcallMain("Shadows of War story", function()
        return SoWStory.through(21)
    end)
    if not ok then return false, err end
    if not owns("Void Beetle Warlord") and not seasonalActive("templesiege") then
        return false, "Void Beetle Warlord is from the Nulgath birthday"
            .. " Temple Siege event, which is not active now"
    end
    local armors = {
        ensureEmpoweredDrakathArmor,
        ensureFireChampionArmor,
        ensureVoidBeetleWarlord,
        -- Ascended Light's quest only needs the Original Drakath Armor
        -- in the bag, while Awescended consumes it, so buy it once here.
        ensureClassicHollowbornPaladinArmor,
        ensureAwescended,
        ensureMalgorArmor,
    }
    for _, build in ipairs(armors) do
        ok, err = build()
        if not ok then return false, err end
    end
    ok, err = ensureGoddessOfWar()
    if not ok then return false, err end
    ok, err = finishQuest()
    if not ok then return false, err end
    return true
end

M.acquire = M.getRGOW

-- Shared with the Hollowborn DoomKnight and Hollowborn Paladin
-- scripts, which build on the same contract, Shadow of Fate and
-- DoomBlade legs.
M.ensureBagItem = ensureBagItem
M.ensureGold = ensureGold
M.ensureHardcoreContract = ensureHardcoreContract
M.ensureHollowbornPaladin = ensureHollowbornPaladin
M.ensureHollowbornShadowOfFate = ensureHollowbornShadowOfFate
M.ensureHollowbornDoomBlade = ensureHollowbornDoomBlade
M.ensureUnidentified25 = ensureUnidentified25

function M.main()
    local ok, err = M.getRGOW()
    if not ok then
        say(tostring(err or "not acquired"))
        return false
    end
    say("acquired")
    return true
end

if IS_MAIN then
    M.main()
end

return M
