--- name: Unlock Forge Enchantments
--- keywords: forge enhancements, enhancement, unlock, forge weapon, forge cape, forge helm, lacerate, smite, praxis, hero's valiance, arcana's concerto, acheron, elysium, dauntless, ravenous, absolution, vainglory, avarice, penitence, lament, vim, examen, anima, pneuma, blacksmithing
--- select[Weapon Enhancement]: None, All, Forge Weapon Enhancement, Lacerate, Smite, Praxis, Hero's Valiance, Arcana's Concerto, Acheron, Elysium, Dauntless, Ravenous
--- select[Cape Enhancement]: None, All, Forge Cape Enhancement, Absolution, Vainglory, Avarice, Penitence, Lament
--- select[Helm Enhancement]: None, All, Forge Helm Enhancement, Vim, Examen, Anima, Pneuma

-- Unlock Forge Enchantments, ported from
-- Enhancement/UnlockForgeEnhancements.cs (ForgeUnlocks): the forge
-- quests that permanently unlock enhancement types at the forge.
-- Each method skips its quest when already completed, gates on
-- Experience (bots/farm/leveling) and Blacksmithing reputation
-- (bots/rep/blacksmithing), then farms the quest items.
--
-- Ported so far: the three base unlocks (Forge Weapon 8738, Forge
-- Cape 8758, Forge Helm 8828), Lacerate (8739) and Smite (8740).
-- The other enhancements are listed in the selects but not ported
-- yet; selecting one stops with a not-ported line. Still to port,
-- with their missing prerequisites: Praxis (Yami no Ronin helpers,
-- Yokai token loop), Hero's Valiance (Fire Champion's Armor,
-- Eternal Drakath set, Lord of Order daily), Arcana's Concerto
-- (Prince Darkon's Poleaxe pre-reqs, Darkon debris, ultra-boss
-- insignias Skua itself cannot farm), Acheron (Dark Box/Key and
-- Void Lodestone chain), Elysium (Awescended, Azalith's Divine
-- Will), Dauntless (Malgor's Armor set, insignia totals), Ravenous
-- (Prime Fiend Shard storyline), the cape chain after Forge Cape
-- (Awe relics are already exported by bots/items/awe-gears), and
-- the helm chain Vim/Examen/Anima/Pneuma (base-class buys ranked
-- up through bots/farm/rank-up-class).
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
local Leveling = require("bots.farm.leveling")
local BlacksmithingRep = require("bots.rep.blacksmithing")
local EscherionChapter = require("bots.story.chaos-lords.01-escherion")
local KitsuneChapter = require("bots.story.chaos-lords.03-kitsune")
local ShadowfallRise = require("bots.story.sepulchure-saga.04-shadowfall-rise")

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

-- Forge quests are not story chains, so the run does not wait on
-- their chain slots; completedBefore guards reruns instead.
local function runQuest(id, steps)
    local ok, err = Class.runQuest(id, steps, {
        waitChain = false,
        register_rewards = true,
    })
    if not ok then
        print(LABEL .. ": quest " .. id .. " failed: " .. tostring(err))
    end
    return ok
end

local function buyItem(shopId, map, item, quant)
    Shared.withdrawBank(item)
    local have = bot.inventory.count(item) + bot.inventory.count(item, "house")
    if have >= quant then return true end
    local missing = quant - have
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
    if not Shared.waitFor(item, before + missing, { timeout = 5000 }) then
        return false, item .. " did not arrive after buying it"
    end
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

-- Vath and the Stalagbite trade vulnerability (CoreBots.KillVath
-- attacks whichever is vulnerable): kill the Stalagbite when it
-- stands, otherwise Vath, until the helm lands.
local function huntVath(item)
    if bot.inventory.owns(item) then return true end
    local arrived = bot.travel("stalagbite")
    if arrived == false then
        return false, "could not join stalagbite"
    end
    bot.checkpoint()
    bot.drop.add(item)
    while not bot.inventory.owns(item) do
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

local NOT_PORTED = {
    ["Praxis"] = true,
    ["Hero's Valiance"] = true,
    ["Arcana's Concerto"] = true,
    ["Acheron"] = true,
    ["Elysium"] = true,
    ["Dauntless"] = true,
    ["Ravenous"] = true,
    ["Absolution"] = true,
    ["Vainglory"] = true,
    ["Avarice"] = true,
    ["Penitence"] = true,
    ["Lament"] = true,
    ["Vim"] = true,
    ["Examen"] = true,
    ["Anima"] = true,
    ["Pneuma"] = true,
}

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
    elseif weapon == "Forge Weapon Enhancement" then
        ok = M.forgeWeaponEnhancement() and ok
    elseif weapon == "Lacerate" then
        ok = M.lacerate() and ok
    elseif weapon == "Smite" then
        ok = M.smite() and ok
    elseif NOT_PORTED[weapon] then
        ok = notPorted(weapon) and ok
    end

    if cape == "All" or cape == "Forge Cape Enhancement" then
        ok = M.forgeCapeEnhancement() and ok
        if cape == "All" then
            print(LABEL .. ": the other cape enhancements are not ported yet")
            ok = false
        end
    elseif NOT_PORTED[cape] then
        ok = notPorted(cape) and ok
    end

    if helm == "All" or helm == "Forge Helm Enhancement" then
        ok = M.forgeHelmEnhancement() and ok
        if helm == "All" then
            print(LABEL .. ": the other helm enhancements are not ported yet")
            ok = false
        end
    elseif NOT_PORTED[helm] then
        ok = notPorted(helm) and ok
    end

    return ok
end

if IS_MAIN then
    M.main()
end

return M
