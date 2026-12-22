--- name: Awe Ascension
--- keywords: awe ascension, awe-scention, awescended, ascended awe, omni armblades, omni cowl, omni wings, armor of awe, helm of awe

-- Awe Ascension, ported from Good/GearOfAwe/Awescended.cs: the
-- slot 400 chain 8035-8042, whose turn-ins sacrifice the base
-- gear (Vaden's Helm, Armor of Zular, Fortitude + Hubris, Shadow
-- Dragon Defender, Silver Exalted Paladin, then Original
-- Drakath Armor, Armor of Awe, Helm of Awe, Sepulchure's
-- Original Helm, Arch DoomKnight and 50 Bin Jett parts), then
-- buy the Awescended set at shop 1994 in the museum.
--
-- Reused instead of reimplemented: leveling (bots.farm.leveling),
-- Armor/Helm of Awe (bots/items/boosted/awe-gears), Blade of Awe rank 10
-- (bots/rep/blade-of-awe + bots/items/boosted/blade-of-awe), Shadow
-- Reaper of Doom, Sepulchure's Original Helm, Arch DoomKnight
-- (its chain banks the armor piece, drawn back for the turn-in),
-- Original Drakath Armor (the 3882 token farm exported by
-- bots/items/boosted/eternal-drakath-set), Silver Exalted Paladin,
-- Fortitude + Hubris, Shadow Dragon Defender, and the Bamboozle,
-- J6 Saga and Djinn Gate stories. The two story_slot skips
-- (567 before Edvard, 1170 before Noxus) go through
-- Shared.updateChain, Skua's Bot.Quests.UpdateQuest.
--
-- Not ported, matching the other ports: Skua's class swaps and
-- GearStore saves (fights use the equipped class, so bring
-- farm/solo-capable ones for the ultras and bosses), its gold
-- boost use around the 8042 turn-in, and its publicRoom hunts.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "Awescended"

local Shared = require("lib.shared")
local Class = require("lib.class")
local Leveling = require("bots.farm.leveling")
local AweGears = require("bots.items.boosted.awe-gears")
local BladeOfAwe = require("bots.items.boosted.blade-of-awe")
local BoARep = require("bots.rep.blade-of-awe")
local ShadowReaper = require("bots.items.boosted.shadow-reaper-of-doom")
local SepHelm = require("bots.items.sepulchures-original-helm")
local ArchDoomKnight = require("bots.items.boosted.arch-doomknight")
local EternalDrakath = require("bots.items.boosted.eternal-drakath-set")
local SilverPaladin = require("bots.class.silver-exalted-paladin")
local FortitudeHubris = require("bots.items.boosted.fortitude-and-hubris")
local ShadowDefender = require("bots.items.shadow-dragon-defender")
local DjinnGate = require("bots.story.djinn-gate")
local Bamboozle = require("bots.story.nation.bamboozle")
local J6Saga = require("bots.story.j6-saga")

local SET_ITEMS = {
    "Awescended", "Awescended Omni Armblades",
    "Awescended Omni Cowl", "Awescended Omni Wings",
}
local SET_SHOP = 1994
local SET_MAP = "museum"

local GRAVELYN_ITEMS = {
    "Empowered Essence", "Gravelyn's Blessing",
    "Painful Memory Bubble", "Burning Passion Flame",
    "Father's Sorrowful Tear", "Gravelyn's DoomFire Token",
    "Necrotic Sword of Doom", "Sepulchure's DoomKnight Armor",
}

local function chainDone(questId)
    return Shared.chainCompleted(bot.quest(questId))
end

local function runQuest(questId, steps)
    local ok, err = Class.runQuest(questId, steps)
    if not ok then return false, err end
    return true
end

-- Story mains that raise on failure (Bamboozle, J6) run under pcall.
local function sagaMain(module, label)
    local called, result = pcall(function() return module.main() end)
    if not called then
        return false, label .. " failed: " .. tostring(result)
    end
    if result == false then
        return false, label .. " did not complete"
    end
    return true
end

local function ensureBagStep(item)
    return function()
        local ok, err = Shared.ensureBag(item)
        if not ok then return false, err end
        return true
    end
end

local function unequipItems(names)
    return function()
        for _, name in ipairs(names) do
            if bot.inventory.count(name, "equipped") > 0 then
                local ok, err = bot.inventory.unequip(name)
                if not ok then
                    return false, "could not unequip " .. name
                        .. ": " .. tostring(err)
                end
                local spent = 0
                while bot.inventory.count(name, "equipped") > 0
                    and spent < 5000 do
                    spent = spent + bot.wait(100)
                end
                if bot.inventory.count(name, "equipped") > 0 then
                    return false, name .. " is still equipped"
                end
            end
        end
        return true
    end
end

local function cell(map, cellName, pad, monster, item, qty)
    return { map = map, cell = cellName, pad = pad,
        monster = monster, item = item, qty = qty or 1 }
end

local function hunt(map, monster, item, qty)
    return { map = map, monster = monster, item = item, qty = qty or 1 }
end

local function levelGate(questId, level)
    if chainDone(questId) then return true end
    if not Leveling.farm(level) then
        return false, "level did not reach " .. level
    end
    return true
end

local function ensureVadenHelm()
    if Shared.ensureBag("Vaden's Helm") then return true end
    bot.drop.add("Vaden Helm Token")
    print(LABEL .. ": farming Vaden Helm Token x333 off Vaden")
    local ok, err = Shared.huntInCell("bonecastlec", "r25", "Bottom",
        "Vaden", "Vaden Helm Token", 333, { timeout = false })
    if not ok then return false, "Vaden Helm Token hunt failed: "
        .. tostring(err) end
    local bought, buyErr = Shared.buyAndWait(1242, "bonecastlec",
        "Vaden's Helm")
    if not bought then
        return false, "Vaden's Helm buy failed: " .. tostring(buyErr)
    end
    return Shared.ensureBag("Vaden's Helm")
end

local function ensureArmorOfZular()
    if Shared.ensureBag("Armor of Zular") then return true end
    local ok, err = sagaMain(DjinnGate, "Djinn Gate story")
    if not ok then return false, err end
    return Shared.ensureBag("Armor of Zular")
end

local function ensureFloozer()
    if Shared.ensureBag("Floozer") then return true end
    bot.drop.add("Rainbow Moonstone")
    bot.drop.add("Floozer")
    if bot.inventory.count("Rainbow Moonstone") < 1 then
        local ok, err = runQuest(7291, {
            hunt("earthstorm", "Sapphire Golem", "Chip of Sapphire"),
            hunt("earthstorm", "Ruby Golem", "Chip of Ruby"),
            hunt("earthstorm", "Emerald Golem", "Chip of Emerald"),
            hunt("earthstorm", "Diamond Golem", "Chip of Diamond"),
        })
        if not ok then return false, err end
        if not Shared.waitFor("Rainbow Moonstone", 1,
            { timeout = 10000 }) then
            return false, "Rainbow Moonstone did not arrive after quest 7291"
        end
    end
    local ok, err = Shared.ensureBag("Rainbow Moonstone")
    if not ok then return false, err end
    ok, err = runQuest(7290, {})
    if not ok then return false, err end
    if not Shared.waitFor("Floozer", 1, { timeout = 10000 }) then
        return false, "Floozer did not arrive after quest 7290"
    end
    return Shared.ensureBag("Floozer")
end

local function ensureValothCannon()
    local cannon = "Valoth's Cannon of Doom"
    if Shared.ensureBag(cannon) then return true end
    bot.drop.add(cannon)
    local ok, err = runQuest(8043, {
        { run = function()
            return Shared.buyAndWait(1212, "crashruins",
                "Valoth's Broken Cannon")
        end },
        { run = function()
            return Shared.buyAndWait(603, "hyperspace", "Peanut")
        end },
        { run = ensureFloozer },
    })
    if not ok then return false, err end
    if not Shared.waitFor(cannon, 1, { timeout = 10000 }) then
        return false, cannon .. " did not arrive after quest 8043"
    end
    return Shared.ensureBag(cannon)
end

local function ensureBladeOfAweRank10()
    if not BoARep.main(10)
        or (bot.faction("Blade of Awe").rank or 0) < 10 then
        return false, "Blade of Awe reputation did not reach rank 10"
    end
    if not BladeOfAwe.main() then
        return false, "Blade of Awe did not arrive"
    end
    return Shared.ensureBag(17585, 1)
end

local function bankGravelynItems()
    for _, name in ipairs(GRAVELYN_ITEMS) do
        if bot.inventory.count(name) > 0 then
            bot.inventory.bankDeposit(name)
        end
    end
    return true
end

local function ensureArchDoomKnight()
    if not bot.inventory.owns("Arch DoomKnight") then
        local ok, err = ArchDoomKnight.getArchDoomKnightHelm()
        if not ok then return false, err end
    end
    return Shared.ensureBag("Arch DoomKnight")
end

local function acquire()
    local allOwned = true
    for _, name in ipairs(SET_ITEMS) do
        if not bot.inventory.owns(name) then allOwned = false break end
    end
    if allOwned then
        print(LABEL .. ": already owned")
        return true
    end

    if not chainDone(8042) then
        local ok, err = levelGate(8035, 25)
        if not ok then return false, err end
        ok, err = runQuest(8035, {
            cell("uppercity", "r3", "Left", "Chaos Egg",
                "Fossilized Egg Yolk", 12),
            { run = function() return Shared.updateChain(567) end },
            cell("lycanwar", "Boss", "Left", "Edvard", "Stone Mask"),
            hunt("odokuro", "O-dokuro", "Ancient Bone", 6),
            hunt("cornelis", "Stone Golem", "Block Head"),
        })
        if not ok then return false, err end

        ok, err = runQuest(8036, {
            cell("deathsrealm", "Frame3", "Down", "Undead Mage",
                "Enchanted Manuscript", 8),
            cell("citadel", "m14", "Left", "Grand Inquisitor",
                "Rite of Renewal"),
            cell("marsh", "Forest3", "Left", "Dark Witch",
                "Coven's Sigil"),
            cell("gilead", "r4", "Left", nil, "Spell Stone", 10),
        })
        if not ok then return false, err end

        ok, err = runQuest(8037, {
            cell("thunderfang", "r2", "Left", "Energy Elemental",
                "Supercharged Gem", 8),
            hunt("lab", "Frank", "Lightning Capacitor", 5),
            cell("boxes", "Boss", "Center", "Sneeviltron",
                "Wooden Control Panel"),
            cell("mqlesson", "Boss", "Left", "Dragonoid",
                "Dragonoid Core"),
        })
        if not ok then return false, err end

        ok, err = runQuest(8038, {
            cell("yokaiwar", "Boss", "Left", "O-dokuro's Head",
                "O-dokuro's Tooth"),
            cell("wardwarf", "r4", "Left", "D'wain Jonsen",
                "D'wain Jonsen's Stinger"),
            cell("mythsongwar", "War2", "Left", nil,
                "Music Pirate's Instrument of War", 6),
            { run = function() return Shared.updateChain(1170) end },
            cell("shadowfallwar", "Inside", "Right", "Noxus",
                "Noxus' Necromancy Robe"),
        })
        if not ok then return false, err end

        ok, err = runQuest(8039, {
            hunt("crashsite", "Barrier Bot", "Dwakel Shield Generator", 2),
            hunt("crashsite", "Dwakel Warrior", "Dwakel Weapon", 10),
            hunt("crashsite", "Mithril Man", "Mithril Man's Power Armor"),
            hunt("crashsite", "ProtoSartorium",
                "Protosartorium's Power Armor"),
        })
        if not ok then return false, err end

        ok, err = levelGate(8040, 50)
        if not ok then return false, err end
        ok, err = runQuest(8040, {
            cell("ledgermayne", "Boss", "Left", "Ledgermayne",
                "The Supreme Arcane Staff"),
            { run = function()
                return Shared.buyAndWait(276, "doomwood",
                    "Blinding Light of Destiny Handle")
            end },
            { run = function()
                return ShadowReaper.getShadowReaperOfDoom()
            end },
            { run = ensureBladeOfAweRank10 },
            cell("cornelis", "Side1", "Left", "Gargoyle",
                "Mirror Shield Fragment", 50),
        })
        if not ok then return false, err end

        ok, err = levelGate(8041, 75)
        if not ok then return false, err end
        ok, err = runQuest(8041, {
            { run = ensureVadenHelm },
            { run = ensureArmorOfZular },
            { run = function()
                return FortitudeHubris.getFortitudeAndHubris()
            end },
            { run = ensureBagStep("Fortitude + Hubris") },
            { run = function()
                return ShadowDefender.getShadowDragonDefender()
            end },
            { run = ensureBagStep("Shadow Dragon Defender") },
            { run = function()
                return SilverPaladin.getSilverExaltedPaladin()
            end },
            { run = ensureBagStep("Silver Exalted Paladin") },
            { run = function()
                return sagaMain(Bamboozle, "Bamboozle story")
            end },
            { run = function() return sagaMain(J6Saga, "J6 Saga") end },
            { run = ensureValothCannon },
            { run = unequipItems({
                "Vaden's Helm", "Armor of Zular", "Fortitude + Hubris",
                "Shadow Dragon Defender", "Silver Exalted Paladin",
                "Valoth's Cannon of Doom",
            }) },
        })
        if not ok then return false, err end

        ok, err = levelGate(8042, 100)
        if not ok then return false, err end
        ok, err = runQuest(8042, {
            { run = function()
                local got, gotErr = AweGears.getArmor()
                if not got then return false, gotErr end
                return Shared.ensureBag("Armor of Awe")
            end },
            { run = function()
                local got, gotErr = AweGears.getHelm()
                if not got then return false, gotErr end
                return Shared.ensureBag("Helm of Awe")
            end },
            { run = function()
                local got, gotErr = SepHelm.getOriginalHelm()
                if not got then return false, gotErr end
                return Shared.ensureBag("Sepulchure's Original Helm")
            end },
            { run = bankGravelynItems },
            { run = ensureArchDoomKnight },
            { run = function()
                local got, gotErr = EternalDrakath.getOriginalDrakathArmor()
                if not got then return false, gotErr end
                return Shared.ensureBag("Original Drakath Armor")
            end },
            { run = function()
                local q = bot.quest(8042)
                if q.isAccepted() then return true end
                local accepted, acceptErr = Shared.acceptQuest(8042)
                if not accepted then return false, acceptErr end
                return true
            end },
            hunt("ectocave", "Ektorax", "Bin Jett's Salvaged Armor Part", 50),
            { run = unequipItems({
                "Original Drakath Armor", "Armor of Awe", "Helm of Awe",
                "Sepulchure's Original Helm", "Arch DoomKnight",
            }) },
        })
        if not ok then return false, err end
    end

    for _, name in ipairs(SET_ITEMS) do
        if not bot.inventory.owns(name) then
            local bought, buyErr = Shared.buyAndWait(SET_SHOP, SET_MAP, name)
            if not bought then
                return false, name .. " buy failed: " .. tostring(buyErr)
            end
            if not bot.inventory.owns(name) then
                return false, name .. " did not arrive after buying it"
            end
        end
    end
    print(LABEL .. ": acquired")
    return true
end

M.getAwescended = acquire
M.acquire = acquire

function M.main()
    local ok, err = acquire()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
