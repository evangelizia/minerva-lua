--- name: Sepulchure's Original Helm
--- keywords: sepulchure's original helm, sepulchure, original helm, helm, gravelyn, doomfire token, royal shadowscythe blade, lore's champion seal, sdka gift

-- Sepulchure's Original Helm, ported from Evil/SepulchuresOriginalHelm.cs.
-- With Sepulchure's DoomKnight Armor owned it is a plain buy at
-- the SDKA Gift shop (shadowfall 1642). Without it: Evil
-- alignment and rep 10, level 70, the AQW Zombies story (which
-- runs Doomwood Part 3's Tech Fortress first), the Mysterious
-- Dungeon story, and the 13 Lords of Chaos finale, then
-- Gravelyn's DoomFire Token (quest 5461), the Royal ShadowScythe
-- Blade (1,000,000 gold, shadowfall 1639) and Lore's Champion
-- Seal (shop 993, a menu shop) for the turn-in at quest 6555. The
-- Royal Blade is sold back after, the way Skua sells it.
-- Token, blade and seal roles cross-checked on their wiki pages
-- (tools/aqw-wiki).
--
-- Gravelyn's DoomFire Token comes from the Dark Throne Hub
-- chain (bots/story/darkthronehub, quests 5455-5461): the
-- blessing branches on the Necrotic Sword of Doom, Sepulchure's
-- DoomKnight Armor, or neither.
--
-- Story modules that raise on failure are pcall-wrapped, the
-- way the class ports wrap their story prerequisites. Fights
-- use the equipped class throughout; bring a solo-capable one
-- for Zombie King Alteon and Dark Sepulchure in AQW Zombies.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Evil = require("bots.rep.evil")
local Leveling = require("bots.farm.leveling")
local GoldFarm = require("bots.farm.gold-farm")
local AQWZombies = require("bots.story.doomwood.aqw-zombies")
local AntiqueShop = require("bots.story.throne-of-darkness.14-antique-shop")
local MysteriousDungeon = require("bots.story.throne-of-darkness.15-mysterious-dungeon")
local DarkThroneHub = require("bots.story.darkthronehub")
local ChaosLords = require("bots.story.chaos-lords.00-chaos-lords")

local HELM = "Sepulchure's Original Helm"
local SDKA_ID = 14474
local TOKEN_ID = 37033
local BLADE_NAME = "Royal ShadowScythe Blade"
local SEAL_NAME = "Lore's Champion Seal"
local EVIL_RANK = 10
local EVIL_ALIGNMENT = 2
local HELM_LEVEL = 70
local BLADE_GOLD = 1000000

local function runStory(main, label)
    local called, result, err = pcall(main)
    if not called then
        return false, label .. ": " .. tostring(result)
    end
    if result == false then
        return false, label .. " did not complete: " .. tostring(err)
    end
    return true
end

-- lib.rep only switches alignment while a rank farm actually runs,
-- so set slot 41 here the way it does (host path first, then wait
-- for the slot to confirm).
local function ensureEvilAlignment()
    if bot.questValue(41) == EVIL_ALIGNMENT then return true end
    local function send()
        if bot.isHost() then
            local ok = pcall(engine.call, "call",
                "world.sendUpdateQuestRequest", { 41, EVIL_ALIGNMENT })
            if ok then return end
        end
        engine.send("updateQuest", 41, EVIL_ALIGNMENT)
    end
    local function wait(ms)
        local spent = 0
        while bot.questValue(41) ~= EVIL_ALIGNMENT and spent < ms do
            spent = spent + bot.wait(250)
        end
    end
    send()
    wait(5000)
    if bot.questValue(41) ~= EVIL_ALIGNMENT then
        send()
        wait(3000)
    end
    if bot.questValue(41) ~= EVIL_ALIGNMENT then
        return false, "alignment did not switch to Evil (slot 41 = "
            .. tostring(bot.questValue(41)) .. ")"
    end
    return true
end

-- The DoomFire Token chain lives in the Dark Throne Hub story
-- module; the helm only sequences its own prereqs around it.
local function gravelynToken()
    return DarkThroneHub.ensureDoomFireToken()
end

-- The DoomFire Token alone, for Hero's Valiance (8741): the same
-- farm getOriginalHelm runs before its turn-in.
function M.ensureDoomFireToken()
    return gravelynToken()
end

function M.getOriginalHelm()
    if bot.inventory.owns(HELM) then
        print("SepulchuresOriginalHelm: already owned")
        return true
    end

    if bot.inventory.owns(SDKA_ID) then
        print("SepulchuresOriginalHelm: buying from the SDKA Gift shop")
        local ok, err = Shared.buyAndWait(1642, "shadowfall", HELM)
        if not ok then return false, err end
        print("SepulchuresOriginalHelm: acquired")
        return true
    end

    local ok, err = ensureEvilAlignment()
    if not ok then return false, err end
    if not Evil.main(EVIL_RANK)
        or (bot.faction("Evil").rank or 0) < EVIL_RANK then
        return false, "Evil reputation did not reach rank " .. EVIL_RANK
    end

    if (tonumber(bot.player.level) or 0) < HELM_LEVEL then
        print("SepulchuresOriginalHelm: leveling to " .. HELM_LEVEL)
        Leveling.farm(HELM_LEVEL)
        if (tonumber(bot.player.level) or 0) < HELM_LEVEL then
            return false, "level did not reach " .. HELM_LEVEL
        end
    end

    ok, err = runStory(AQWZombies.main, "AQW Zombies (Doomwood)")
    if not ok then return false, err end
    ok, err = runStory(AntiqueShop.main, "Antique Shop (Throne of Darkness)")
    if not ok then return false, err end
    ok, err = runStory(MysteriousDungeon.main, "Mysterious Dungeon")
    if not ok then return false, err end
    ok, err = runStory(ChaosLords.main, "13 Lords of Chaos")
    if not ok then return false, err end

    if not bot.inventory.owns(TOKEN_ID)
        or not bot.inventory.owns(BLADE_NAME)
        or not bot.inventory.owns(SEAL_NAME) then
        ok, err = gravelynToken()
        if not ok then return false, err end

        if not bot.inventory.owns(BLADE_NAME) then
            print("SepulchuresOriginalHelm: farming " .. BLADE_GOLD
                .. " gold for the Royal ShadowScythe Blade")
            if not GoldFarm.farm(BLADE_GOLD) then
                return false, "gold did not reach " .. BLADE_GOLD
                    .. " for the Royal ShadowScythe Blade"
            end
            ok, err = Shared.buyAndWait(1639, "shadowfall", BLADE_NAME)
            if not ok then return false, err end
        end

        if not bot.inventory.owns(SEAL_NAME) then
            -- Shop 993 is a menu shop: it loads from the current map, the
            -- way Skua buys it from Bot.Map.Name after the blade.
            ok, err = Shared.buyAndWait(993, bot.player.map, SEAL_NAME)
            if not ok then return false, err end
        end
    end

    print("SepulchuresOriginalHelm: turning in quest 6555")
    local before = bot.inventory.count(HELM)
    ok, err = Class.runQuest(6555, {})
    if not ok then return false, err end
    if not Shared.waitFor(HELM, before + 1, { timeout = 5000 }) then
        return false, HELM .. " did not arrive after quest 6555"
    end

    -- The Royal Blade goes back on the rack, the way Skua sells it.
    pcall(function()
        local held = bot.inventory.count(BLADE_NAME)
        if held > 0 then
            bot.shop(1639, "shadowfall"):open()
            bot.inventory.sell(BLADE_NAME, held)
        end
    end)

    print("SepulchuresOriginalHelm: acquired")
    return true
end

M.acquire = M.getOriginalHelm

function M.main()
    local ok, err = M.getOriginalHelm()
    if not ok then
        print("SepulchuresOriginalHelm: " .. tostring(err))
        print("SepulchuresOriginalHelm: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
