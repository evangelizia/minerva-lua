--- name: Arch DoomKnight Helm
--- keywords: arch doomknight helm, adk, arch doomknight, a means to an end, gathering power, deaths door, chaotic lords, verus doomknight

-- Arch DoomKnight Helm, ported from Evil/ADK.cs (AMeansToAnEnd
-- with HelmOnly) in refs/skua-scripts: the four-quest chain
-- Gathering Power (6795), Death's Door (6796), Chaotic Lords
-- (6797) and A Means to an End (6798, slot 301 values 1-4),
-- whose last turn-in pays the Arch DoomKnight, its Open Helm
-- and the Helm. Cross-checked against the wiki and live quest
-- data (tools/aqw-wiki, minerva-dbg): 6795 needs Evil rank 7
-- (78400 rep), the boss items are plain drops, and the chain
-- rewards land as itemsS equipment.
--
-- Reused instead of reimplemented: the 13 Lords of Chaos saga
-- (bots/story/chaos-lords/00-chaos-lords, which Skua's
-- Wolfwing() call assumes has run, so the chapters before
-- Wolfwing run first and skip when complete), the Evil
-- reputation farm (bots/rep/evil), the BattleUnderB Undead
-- Energy farm (lib.minecrafting unlock, then the cell hunt
-- the way SDKA farms it), the Escherion and Kitsune boss
-- rules (rules.escherion, rules.kitsune), and the quest
-- runner (lib.class). Each quest's rewards are banked after
-- its turn-in, the way Skua banks the Q1-Q4 item lists.
--
-- Not ported, matching the other item ports: Skua's
-- EquipClass(Farm/Solo) swaps (fights use the equipped class,
-- so bring suitable classes for Escherion, Vath, Death and
-- the ultras), KillEscherion's aggro handling beyond the
-- shared staff-blocker rules, and KillXiang's class auto-equip
-- (the Xiang hunt is a plain cell hunt). The Vath sword hunt
-- keeps Skua's stalagbite-first order (MapID 8 before Vath,
-- MapID 7) with a timeout, so an unkillable Vath stops the
-- script instead of spinning forever.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local Class = require("lib.class")
local MineCrafting = require("lib.minecrafting")
local Evil = require("bots.rep.evil")
local ChaosLords = require("bots.story.chaos-lords.00-chaos-lords")

local HELM = "Arch DoomKnight Helm"
local EVIL_RANK = 7
local EVIL_ALIGNMENT = 2
local VATH_TIMEOUT = 600000

local DROPS = {
    "Arch DoomKnight Cape", "Undead Energy", "Human Souls",
    "Dragon Energy", "Arch DoomKnight Cape Sword",
    "Arch DoomKnight Polearm", "Death's Power", "Souls of the Dead",
    "Arch DoomKnight Sword", "Arch DoomKnight's Edge",
    "Escherion's Helm", "Legendary Sword of Dragon Control",
    "Hanzamune Dragon Koi Blade", "Wolfwing Armor",
    "One Eyed Doll Breaker", "Ledgermayne", "Tibicenas",
    "Soul of Chaos Armor", "Chaos Lionfang Armor",
    "Shorn Chaos King Crown", "Xiang Chaos", "Drakath's Sword",
    "Dragonoid of Hours", "Chaorrupted Hourglass", "Chaotic Power",
    "Arch DoomKnight", "Arch DoomKnight Open Helm", HELM,
    "Ultimate Darkness Gem", "(Necro) Scroll of Dark Arts",
    "Doom Heart", "Dread Knight Cleaver", "Reaper's Soul",
    "Desolich's Undead Eye",
}

local function nameKey(text)
    return tostring(text or ""):lower()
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

-- lib.rep only switches alignment while a rank farm actually
-- runs, so set slot 41 here the way it does (host path first,
-- then wait for the slot to confirm).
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

local function ensureEvilRank()
    local ok, err = ensureEvilAlignment()
    if not ok then return false, err end
    if (bot.faction("Evil").rank or 0) >= EVIL_RANK then return true end
    if not Evil.main(EVIL_RANK)
        or (bot.faction("Evil").rank or 0) < EVIL_RANK then
        return false, "Evil reputation did not reach rank " .. EVIL_RANK
    end
    return true
end

local function battleUnderB(item, qty)
    if bot.inventory.count(item) >= qty then return true end
    local ok, err = MineCrafting.unlock()
    if not ok then return false, err end
    bot.drop.add(item)
    local hunted, huntErr = Shared.huntInCell("battleunderb", "Enter",
        "Spawn", nil, item, qty, { timeout = false })
    if not hunted then return false, huntErr end
    return true
end

-- Skua banks each ADK quest's reward equipment after its
-- turn-in, so the bag stays clear for the next hunt.
local function bankRewards(q)
    local data = q.data()
    local rewards = data and data.reward_items and data.reward_items.itemsS
    for _, reward in ipairs(rewards or {}) do
        if reward.item_id and reward.item_id > 0
            and bot.inventory.count(reward.item_id) > 0 then
            bot.inventory.bankDeposit(reward.item_id)
        end
    end
end

local function runQuest(id, steps)
    return Class.runQuest(id, steps, { afterTurnIn = bankRewards })
end

local function updateChain(questId)
    local ok, err = Shared.updateChain(questId)
    if err then print("ArchDoomKnight: " .. tostring(err)) end
    return ok, err
end

-- Vath is guarded by the stalagbite (MapID 8) in r2: kill it
-- first whenever it stands, then Vath (MapID 7), until the
-- sword lands. Bounded so a class that cannot kill them
-- stops instead of spinning.
local function huntVathSword()
    local item = "Legendary Sword of Dragon Control"
    if bot.inventory.count(item) >= 1 then return true end
    bot.drop.add(item)
    local arrived = bot.travel("stalagbite", "r2", "Left")
    if arrived == false then
        return false, "could not join stalagbite"
    end
    bot.checkpoint()
    local started = engine.now()
    while bot.inventory.count(item) < 1 do
        if engine.now() - started >= VATH_TIMEOUT then
            bot.checkpoint(nil)
            return false, "Vath hunt timed out after " .. VATH_TIMEOUT
                .. " ms holding " .. bot.inventory.count(item) .. " " .. item
        end
        if nameKey(bot.cell()) ~= "r2" then
            if bot.travel("stalagbite", "r2", "Left") == false then
                bot.checkpoint(nil)
                return false, "could not reach stalagbite r2"
            end
            bot.checkpoint()
        end
        if bot.monster(8) then
            bot.kill(8, { timeout = 120000 })
        elseif bot.monster(7) then
            bot.kill(7, { timeout = 180000 })
            bot.drop.pickup({ item })
        else
            bot.wait(500)
        end
    end
    bot.checkpoint(nil)
    return true
end

local function huntEscherion(item, qty)
    bot.combat.rules("Escherion", "rules.escherion")
    return Shared.huntInCell("escherion", "Boss", "Left", "Escherion",
        item, qty, { timeout = false })
end

local function huntKitsuneBlade()
    if bot.inventory.count("Hanzamune Dragon Koi Blade") >= 1 then
        return true
    end
    bot.combat.rules("Kitsune", "rules.kitsune")
    bot.drop.add("Hanzamune Dragon Koi Blade")
    return Shared.huntItem("kitsune", {
        monster = "Kitsune", cell = "Boss", pad = "Left",
        item = "Hanzamune Dragon Koi Blade", qty = 1,
    }, { timeout = false })
end

-- The four ADK quests in chain order, with the hunts Skua
-- runs for each. Items and quantities cross-checked live
-- against each quest's turn-in definition.
local QUESTS = {
    [6795] = {
        { run = function() return battleUnderB("Undead Energy", 1800) end },
        { map = "noxustower", cell = "r13", pad = "Left",
            item = "Human Souls", qty = 500 },
        { map = "lair", monster = "Water Draconian",
            item = "Dragon Energy", qty = 600 },
    },
    [6796] = {
        { map = "shadowattack", cell = "Boss", pad = "Left",
            monster = "Death", item = "Death's Power", qty = 1 },
        { map = "shadowattack", cell = "Boss", pad = "Left",
            monster = "Death", item = "Souls of the Dead", qty = 400 },
    },
    [6797] = {
        { run = function() return huntEscherion("Escherion's Helm", 1) end },
        { run = function() return huntEscherion("Chaotic Power", 13) end },
        { run = huntVathSword },
        { run = huntKitsuneBlade },
        { map = "wolfwing", monster = "Wolfwing",
            item = "Wolfwing Armor", qty = 1 },
        { map = "palooza", monster = "Kimberly",
            item = "One Eyed Doll Breaker", qty = 1 },
        { run = function()
            bot.combat.rules("Ledgermayne", "rules.ledgermayne")
            return Shared.huntMonster("ledgermayne", "Ledgermayne",
                "Ledgermayne", 1, { timeout = false })
        end },
        { map = "djinn", monster = "Tibicenas",
            item = "Tibicenas", qty = 1 },
        { map = "dreamnexus", monster = "Khasaanda",
            item = "Soul of Chaos Armor", qty = 1 },
        { run = function() return updateChain(2814) end },
        { map = "stormtemple", monster = "Chaos Lord Lionfang",
            item = "Chaos Lionfang Armor", qty = 1 },
        { map = "swordhavenfalls", monster = "Chaos Lord Alteon",
            item = "Shorn Chaos King Crown", qty = 1 },
        { map = "mirrorportal", cell = "r4", pad = "Right",
            monster = "Chaos Lord Xiang", item = "Xiang Chaos", qty = 1 },
        { map = "ultradrakath", monster = "Champion of Chaos",
            item = "Drakath's Sword", qty = 1 },
        { map = "mqlesson", monster = "Dragonoid",
            item = "Dragonoid of Hours", qty = 1 },
        { map = "timespace", monster = "Chaos Lord Iadoa",
            item = "Chaorrupted Hourglass", qty = 1 },
    },
    [6798] = {
        { map = "shadowfallwar", monster = "Skeletal Fire Mage",
            item = "Ultimate Darkness Gem", qty = 50 },
        { run = function() return battleUnderB("Undead Energy", 2000) end },
        { map = "epicvordred", monster = "Ultra Vordred",
            item = "(Necro) Scroll of Dark Arts", qty = 2 },
        { map = "sepulchurebattle", monster = "ULTRA Sepulchure",
            item = "Doom Heart", qty = 1 },
        { map = "sepulchure", monster = "Dark Sepulchure",
            item = "Dread Knight Cleaver", qty = 1 },
        { map = "thevoid", monster = "Reaper",
            item = "Reaper's Soul", qty = 1 },
        { map = "desolich", monster = "Desolich",
            item = "Desolich's Undead Eye", qty = 2 },
    },
}

function M.getArchDoomKnightHelm()
    if bot.inventory.owns(HELM) then
        print("ArchDoomKnight: already owned")
        return true
    end
    bot.drop.add(DROPS)

    local ok, err = runStory(ChaosLords.main, "13 Lords of Chaos")
    if not ok then return false, err end
    ok, err = ensureEvilRank()
    if not ok then return false, err end

    for _, id in ipairs({ 6795, 6796, 6797, 6798 }) do
        ok, err = runQuest(id, QUESTS[id])
        if not ok then
            return false, "quest " .. id .. ": " .. tostring(err)
        end
        print("ArchDoomKnight: quest " .. id .. " complete")
    end

    if not bot.inventory.owns(HELM) then
        return false, HELM .. " did not arrive after quest 6798"
    end
    print("ArchDoomKnight: acquired")
    return true
end

M.acquire = M.getArchDoomKnightHelm

function M.main()
    local ok, err = M.getArchDoomKnightHelm()
    if not ok then
        print("ArchDoomKnight: " .. tostring(err))
        print("ArchDoomKnight: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
