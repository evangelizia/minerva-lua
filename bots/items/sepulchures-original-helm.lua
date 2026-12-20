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
-- Seal (shop 993, bookoflore) for the turn-in at quest 6555. The
-- Royal Blade is sold back after, the way Skua sells it.
-- Token, blade and seal roles cross-checked on their wiki pages
-- (tools/aqw-wiki).
--
-- Gravelyn's Blessing branches on what the account owns: the
-- Necrotic Sword of Doom (quest 5455), Sepulchure's DoomKnight
-- Armor (5456), or neither (5457, Essence of the Doomlord from
-- necrodungeon's ninth placement). The token chain's temporary
-- hunted items and quantities come from each quest's turn-in
-- definition at runtime.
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
local ChaosLords = require("bots.story.chaos-lords.00-chaos-lords")

local HELM = "Sepulchure's Original Helm"
local SDKA_ID = 14474
local TOKEN_ID = 37033
local TOKEN_NAME = "Gravelyn's DoomFire Token"
local BLADE_NAME = "Royal ShadowScythe Blade"
local SEAL_NAME = "Lore's Champion Seal"
local EVIL_RANK = 10
local EVIL_ALIGNMENT = 2
local HELM_LEVEL = 70
local BLADE_GOLD = 1000000

local function have(item, qty)
    return bot.inventory.count(item) >= (qty or 1)
end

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

local function turninNeed(q)
    local data = q.data()
    if not data or not data.turnin or #data.turnin == 0 then return nil end
    return data.turnin[1]
end

local function tempQuest(questId, reward, huntFn)
    if have(reward) then return true end
    bot.drop.add(reward)
    local q, acceptErr = Shared.acceptQuest(questId)
    if not q then
        return false, "quest " .. questId .. " did not accept: "
            .. tostring(acceptErr)
    end
    local ok, err = huntFn(q)
    if not ok then return false, err end
    local before = bot.inventory.count(reward)
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. questId .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not Shared.waitFor(reward, before + 1, { timeout = 5000 }) then
        return false, tostring(reward) .. " did not arrive after quest "
            .. questId .. " turn-in"
    end
    return true
end

local function gravelynToken()
    if bot.inventory.owns(TOKEN_ID) then return true end
    bot.drop.add(TOKEN_NAME)
    while not bot.inventory.owns(TOKEN_ID) do
        if not have("Gravelyn's Blessing") then
            local ok, err
            if bot.inventory.owns("Necrotic Sword of Doom") then
                Shared.ensureBag("Necrotic Sword of Doom", 1)
                print("SepulchuresOriginalHelm: Gravelyn's Blessing "
                    .. "via the Necrotic Sword (quest 5455)")
                ok, err = Class.runQuest(5455, {})
            elseif bot.inventory.owns(SDKA_ID) then
                Shared.ensureBag(SDKA_ID, 1)
                print("SepulchuresOriginalHelm: Gravelyn's Blessing "
                    .. "via the DoomKnight Armor (quest 5456)")
                ok, err = Class.runQuest(5456, {})
            else
                print("SepulchuresOriginalHelm: Gravelyn's Blessing "
                    .. "via Essence of the Doomlord (quest 5457)")
                ok, err = tempQuest(5457, "Gravelyn's Blessing", function(q)
                    local need = turninNeed(q)
                    local row = engine.placements()[9]
                    if not row then
                        return false, "no ninth placement in necrodungeon"
                    end
                    local hunted, huntErr = Shared.huntInCell("necrodungeon",
                        row.cell, nil, 9,
                        need and need.item or "Essence of the Doomlord",
                        need and need.qty or 1, { timeout = false, quest = q })
                    if not hunted then return false, huntErr end
                    return true
                end)
            end
            if not ok then return false, err end
            if not have("Gravelyn's Blessing") then
                return false, "Gravelyn's Blessing did not arrive"
            end
        end

        local steps = {
            function()
                return tempQuest(5458, "Painful Memory Bubble", function(q)
                    local need = turninNeed(q)
                    local hunted, huntErr = Shared.huntInCell(
                        "swordhavenfalls", "r10", "Left", 1,
                        need and need.item or "Doomed Memories",
                        need and need.qty or 1, { timeout = false, quest = q })
                    if not hunted then return false, huntErr end
                    return true
                end)
            end,
            function()
                return tempQuest(5459, "Burning Passion Flame", function(q)
                    local need = turninNeed(q)
                    local hunted, huntErr = Shared.huntMonster("shadowstrike",
                        "Sepulchuroth",
                        need and need.item or "Sepulchuroth's Undying Flame",
                        need and need.qty or 1, { timeout = false, quest = q })
                    if not hunted then return false, huntErr end
                    return true
                end)
            end,
            function()
                return tempQuest(5460, "Father's Sorrowful Tear", function(q)
                    local need = turninNeed(q)
                    local hunted, huntErr = Shared.huntMonster("shadowfall",
                        "Shadow of the Past",
                        need and need.item or "Father's Anger",
                        need and need.qty or 1, { timeout = false, quest = q })
                    if not hunted then return false, huntErr end
                    return true
                end)
            end,
        }
        for _, step in ipairs(steps) do
            local ok, err = step()
            if not ok then return false, err end
        end

        if not have("Empowered Essence", 13) then
            bot.drop.add("Empowered Essence")
            local hunted, huntErr = Shared.huntInCell("shadowrealmpast",
                "Enter", "Spawn", nil, "Empowered Essence", 13,
                { timeout = false })
            if not hunted then
                return false, "Empowered Essence hunt: " .. tostring(huntErr)
            end
        end

        Shared.ensureBag("Gravelyn's Blessing", 1)
        Shared.ensureBag("Painful Memory Bubble", 1)
        Shared.ensureBag("Burning Passion Flame", 1)
        Shared.ensureBag("Father's Sorrowful Tear", 1)
        Shared.ensureBag("Empowered Essence", 13)

        local q, acceptErr = Shared.acceptQuest(5461)
        if not q then
            return false, "quest 5461 did not accept: "
                .. tostring(acceptErr)
        end
        local before = bot.inventory.count(TOKEN_NAME)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest 5461 turn-in failed: "
                .. tostring(turnErr)
        end
        if not Shared.waitFor(TOKEN_NAME, before + 1, { timeout = 5000 }) then
            return false, TOKEN_NAME .. " did not arrive after quest 5461"
        end
    end
    return true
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
            ok, err = Shared.buyAndWait(993, "bookoflore", SEAL_NAME)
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
