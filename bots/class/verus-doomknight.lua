--- name: Verus DoomKnight Class
--- keywords: verus doomknight, vdk, verus, doomknight, class, termina temple, mysterious stranger, unleash doom
--- select[Rank up to 10]: Yes, No

-- Verus DoomKnight class unlock, ported from
-- Other/Classes/VerusDoomKnight.cs (GetClass) in
-- refs/skua-scripts: the eight once-only quests at A
-- Mysterious Stranger in terminatemple (slot 523 values
-- 1-8, levels 40-80), then buy the class (item 73608) from
-- shop 2343 in terminatemple and rank it to 10. Cross-checked
-- against the wiki (tools/aqw-wiki: Verus DoomKnight Class,
-- A Mysterious Stranger's Quests, Xyfrag's Slimy Tooth) and
-- against live quest and shop data (minerva-dbg): the
-- ValleyOfDoom MapID 25, Necrodungeon 47, StonewoodDeep 16
-- and Wanders 46 hunts resolve their cells from placements
-- at runtime, and the tooth and fang merge at thevoid shop
-- 1406 is Void Energy x50 plus a Gold Voucher 500k each.
--
-- Reused instead of reimplemented: leveling to 80
-- (bots/farm/leveling), Evil rank 10 for Life Carve
-- (bots/rep/evil, with the alignment set the way
-- lib.rep does it), ShadowReaper Of Doom
-- (bots/items/boosted/shadow-reaper-of-doom), Sepulchure's Original
-- Helm (bots/items/sepulchures-original-helm), the Arch
-- DoomKnight Helm chain (bots/items/boosted/arch-doomknight),
-- Dragonlord of Evil (bots/farm/merges/termina-temple) and
-- DoomTech DoomKnight (bots/farm/merges/doompirate-haul),
-- Gold Voucher 500k buys (lib.gold-voucher, with held gold:
-- no gold farm here, so a short balance stops the Doom
-- Spikes tooth and fang buys until the gold is brought),
-- the Voice in the Sea rules and Vigil prep
-- (rules.seavoice, party.vigil, the way the SeaVoice merge
-- fights it), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- Not ported, matching the other class ports: Skua's
-- EquipClass(Solo/Farm) swaps, KillDoomKitten's DoT-class
-- auto-equip, GearStore and enhancement handling, the
-- Infernal Arena optimized loadout for the Deadly Duo, and
-- FightVoiceInTheSea's Vainglory cape strip. Fights use the
-- equipped class, so bring suitable classes for the ultra
-- hunts, the Deadly Duo and DoomKitten. DoomTech DoomKnight
-- merges at the haul shop in doompirate (see the haul merge);
-- a rerun resumes from the bag if that step stops.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local Leveling = require("bots.farm.leveling")
local Evil = require("bots.rep.evil")
local RankUp = require("bots.farm.rank-up-class")
local Voucher = require("lib.gold-voucher")
local SRoD = require("bots.items.boosted.shadow-reaper-of-doom")
local OriginalHelm = require("bots.items.sepulchures-original-helm")
local ArchDoomKnight = require("bots.items.boosted.arch-doomknight")
local TerminaMerge = require("bots.farm.merges.termina-temple")
local DoomPirateHaul = require("bots.farm.merges.doompirate-haul")

local CLASS = "Verus DoomKnight"
local CLASS_SHOP = 2343
local CLASS_MAP = "terminatemple"
local LEVEL = 80
local EVIL_RANK = 10
local EVIL_ALIGNMENT = 2
local TOOTH = "Xyfrag's Slimy Tooth"
local TOOTH_QTY = 5
local FANG = "Nerfkitten's Fang"
local FANG_QTY = 3
local TOOTH_SHOP = 1406
local TOOTH_MAP = "thevoid"
local VOUCHER = "Gold Voucher 500k"

local NECROTIC_ITEMS = {
    "ShadowReaper Of Doom", "Sepulchure's Original Helm",
    "Arch DoomKnight Helm", "Dragonlord of Evil",
    "DoomTech DoomKnight",
}

local DROPS = {
    "Fear's Bones", "Gray Matter", "Titanic Spine",
    "Doom Knight Plating", "The Mask of the Skulls",
    "Doom Worshipper's Blade Of Doom", "Empress' ShadowCloak",
    "Cybernetic Doom Blade", "Asherion Armor",
    "Shadowflame Spike", "Light Fiend Horn", "Underworld Soul Glow",
    "Gold Hammer Chip", "Shimmering Tentacle",
    "Trace of Light", "Trace of Dark", "Trace of Wind", "Trace of Earth",
    "Trace of Energy", "Trace of Ice", "Trace of Water", "Trace of Fire",
    "Trace of Bacon", "Soul of Alteon", "Soul of Dethrix",
    "Soul of Sepulchuroth", "Soul of Drakath", "Soul of Gravelyn",
    "Soul of Doom", TOOTH, FANG, "Void Energy", "Doomkitten's Molar",
    "Maw of the Sea", "Deadly Duo's Decayed Denture",
    "Inquisitor Bones", "Refined Metal", "Dragon Skin",
    "PaladinSlayer's Skull",
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function huntMapId(map, mapId, item, qty)
    local arrived = bot.travel(map)
    if arrived == false then
        return false, "could not join " .. map
    end
    local cell
    for id, row in pairs(engine.placements()) do
        if tonumber(id) == mapId then
            cell = row.cell
            break
        end
    end
    if not cell then
        return false, "no placement for monster " .. mapId
            .. " in " .. map
    end
    return Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false })
end

-- Skua sends UpdateQuest before hunts whose chains it opens
-- (8777 for the Titanic hunt, 7646 and 7650 in Doomwood
-- Part 3, 3773 before Life Carve); only move the slot forward.
local function updateChain(questId)
    local ok, err = Shared.updateChain(questId)
    if err then print("VerusDoomKnight: " .. tostring(err)) end
    return ok, err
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

-- A turn-in refuses equipped or banked requirements, so draw
-- banked copies in and take worn ones off first.
local function ensureInBag(item)
    if bot.inventory.count(item) >= 1 then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(item)
        if not ok then return false, err end
        local spent = 0
        while bot.inventory.count(item, "equipped") > 0 and spent < 5000 do
            spent = spent + bot.wait(250)
        end
        if bot.inventory.count(item) >= 1 then return true end
    end
    return Shared.ensureBag(item, 1)
end

-- An equipment drop step: a banked copy counts first, so a
-- rerun does not refarm a rare drop it already owns in bank.
local function equipmentStep(item, huntFn)
    return { run = function()
        if Shared.ensureBag(item, 1) then return true end
        local ok, err = huntFn()
        if not ok then return false, err end
        return true
    end }
end

local function ensureMerge(module, item)
    if bot.inventory.owns(item) then return true end
    local ok = module.buy(item, 1)
    if not ok then
        return false, "could not merge or buy " .. item
    end
    if not bot.inventory.owns(item) then
        return false, item .. " did not arrive after merging it"
    end
    return true
end

-- The tooth and fang are Void Merge buys (50 Void Energy and
-- one Gold Voucher 500k each): Skua farms only the energy and
-- assumes the vouchers, here the missing vouchers are bought
-- with held gold first, then the energy, then the buys.
local function ensureToothFang()
    Shared.ensureBag(TOOTH, TOOTH_QTY)
    Shared.ensureBag(FANG, FANG_QTY)
    local teethMissing = TOOTH_QTY - bot.inventory.count(TOOTH)
    local fangMissing = FANG_QTY - bot.inventory.count(FANG)
    if teethMissing <= 0 and fangMissing <= 0 then return true end
    local merges = math.max(teethMissing, 0) + math.max(fangMissing, 0)

    local ok, err = Voucher.buy("500k", merges)
    if not ok then
        return false, VOUCHER .. ": " .. tostring(err)
    end
    ok, err = Shared.ensureBag(VOUCHER, merges)
    if not ok then return false, err end

    local energyNeed = merges * 50
    Shared.ensureBag("Void Energy", energyNeed)
    if bot.inventory.count("Void Energy") < energyNeed then
        bot.drop.add("Void Energy")
        local hunted, huntErr = Shared.huntMonster(TOOTH_MAP, "Ninja",
            "Void Energy", energyNeed, { timeout = false })
        if not hunted then
            return false, "Void Energy hunt: " .. tostring(huntErr)
        end
    end

    if teethMissing > 0 then
        ok, err = Shared.buyAndWait(TOOTH_SHOP, TOOTH_MAP, TOOTH,
            teethMissing)
        if not ok then return false, err end
    end
    if fangMissing > 0 then
        ok, err = Shared.buyAndWait(TOOTH_SHOP, TOOTH_MAP, FANG,
            fangMissing)
        if not ok then return false, err end
    end
    return true
end

local function ensureVoiceMaw()
    if bot.inventory.count("Maw of the Sea") >= 10 then return true end
    bot.combat.rules("Voice in the Sea", "rules.seavoice")
    local ready, err = bot.party.prepare("Vigil", "party.vigil",
        { timeout = 60000 })
    if not ready then
        return false, "Vigil preparation failed: " .. tostring(err)
    end
    return Shared.huntInCell("seavoice", "r2", "Left", "Voice in the Sea",
        "Maw of the Sea", 10, { timeout = false })
end

local function ensureNecroticItemsInBag()
    for _, item in ipairs(NECROTIC_ITEMS) do
        local ok, err = ensureInBag(item)
        if not ok then
            return false, item .. " is not in the bag for quest 9414: "
                .. tostring(err)
        end
    end
    return true
end

local function stop(ok, err)
    if not ok then
        print("VerusDoomKnight: " .. tostring(err or "stage failed"))
        print("VerusDoomKnight: not acquired")
    end
    return ok
end

function M.getVerusDoomKnight(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if bot.inventory.owns(CLASS) then
        print("VerusDoomKnight: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS,
            { label = "VerusDoomKnight" }) then
            return false, "Verus DoomKnight owned but rank 10 not reached"
        end
        return true
    end

    bot.drop.add(DROPS)

    if not stop(Leveling.main(LEVEL)) then
        return false, "level " .. LEVEL .. " not reached"
    end

    -- Body, Soul and, Domination (9411, level 40).
    if not stop(Class.runQuest(9411, {
        { map = "underrealm", monster = "Fear",
            item = "Fear's Bones", qty = 13 },
        { map = "brainmeat", monster = "Brain Matter",
            item = "Gray Matter", qty = 13 },
        { run = function() return updateChain(8777) end },
        { map = "titanattack", monster = "Titanic DoomKnight",
            item = "Titanic Spine", qty = 13 },
        { run = function()
            return huntMapId("valleyofdoom", 25, "Doom Knight Plating", 13)
        end },
    })) then return false end
    print("VerusDoomKnight: quest 9411 complete")

    -- Of the Same Cloak (9412, level 50).
    if not stop(Class.runQuest(9412, {
        equipmentStep("The Mask of the Skulls", function()
            return huntMapId("necrodungeon", 47, "The Mask of the Skulls", 1)
        end),
        equipmentStep("Doom Worshipper's Blade Of Doom", function()
            return Shared.huntMonster("lumafortress", "Corrupted Luma",
                "Doom Worshipper's Blade Of Doom", 1, { timeout = false })
        end),
        equipmentStep("Empress' ShadowCloak", function()
            print("VerusDoomKnight: Empress' ShadowCloak has a fairly "
                .. "low droprate, so this hunt can take hours")
            return Shared.huntMonster("innershadows", "Krahen",
                "Empress' ShadowCloak", 1, { timeout = false })
        end),
        { run = function() return updateChain(7646) end },
        equipmentStep("Cybernetic Doom Blade", function()
            return Shared.huntMonster("techfortress", "MechaVortrix",
                "Cybernetic Doom Blade", 1, { timeout = false })
        end),
        { run = function() return updateChain(7650) end },
        equipmentStep("Asherion Armor", function()
            return huntMapId("stonewooddeep", 16, "Asherion Armor", 1)
        end),
    })) then return false end
    print("VerusDoomKnight: quest 9412 complete")

    -- Refracted Light (9413, level 60).
    if not stop(Class.runQuest(9413, {
        { map = "brightshadow", monster = "Shadowflame Paladin",
            item = "Shadowflame Spike", qty = 150 },
        { map = "fiendshard", monster = "Paladin Fiend",
            item = "Light Fiend Horn", qty = 150 },
        { map = "legionarena", monster = "Dark Legion Paladin",
            item = "Underworld Soul Glow", qty = 50 },
        { map = "noxustower", monster = "General Goldhammer",
            item = "Gold Hammer Chip", qty = 1 },
        { map = "chaoslab", monster = "Chaos Artix",
            item = "Shimmering Tentacle", qty = 20 },
    })) then return false end
    print("VerusDoomKnight: quest 9413 complete")

    -- Life Carve (9417, level 70, Evil rank 10).
    if not stop(ensureEvilRank()) then return false end
    updateChain(3773)
    if not stop(Class.runQuest(9417, {
        { run = function()
            return huntMapId("wanders", 46, "Trace of Light", 8)
        end },
        { map = "lightguardwar", monster = "Extreme Noxus",
            item = "Trace of Dark", qty = 8 },
        { map = "eternalchaos", monster = "Bandit Drakath",
            item = "Trace of Wind", qty = 8 },
        { map = "quibblehunt", monster = "Entropy Dragon",
            item = "Trace of Earth", qty = 8 },
        { map = "crashsite", monster = "ProtoSartorium",
            item = "Trace of Energy", qty = 8 },
        { map = "northlands", monster = "Aisha's Drake",
            item = "Trace of Ice", qty = 8 },
        { map = "deepchaos", monster = "Kathool",
            item = "Trace of Water", qty = 8 },
        { map = "drakonnan", monster = "Ultra Drakonnan",
            item = "Trace of Fire", qty = 8 },
        { map = "battlefowl", monster = "Zeuster Projection",
            item = "Trace of Bacon", qty = 1 },
    })) then return false end
    print("VerusDoomKnight: quest 9417 complete")

    -- Soul Fracture (9416, level 75).
    if not stop(Class.runQuest(9416, {
        { map = "ultraalteon", monster = "Ultra Chaos Alteon",
            item = "Soul of Alteon", qty = 40 },
        { map = "ebondungeon", monster = "Dethrix",
            item = "Soul of Dethrix", qty = 40 },
        { map = "shadowstrike", monster = "Sepulchuroth",
            item = "Soul of Sepulchuroth", qty = 40 },
        { map = "ultradrakath", monster = "Champion of Chaos",
            item = "Soul of Drakath", qty = 40 },
        { map = "ebilcorphq", monster = "Gravelyn",
            item = "Soul of Gravelyn", qty = 40 },
        { map = "shadowvoid", monster = "Fragment of Doom",
            item = "Soul of Doom", qty = 40 },
    })) then return false end
    print("VerusDoomKnight: quest 9416 complete")

    -- Doom Spikes (9418, level 80).
    bot.combat.rules("Deadly Duo", "rules.deadly-duo")
    if not stop(Class.runQuest(9418, {
        { map = "doomkitten", monster = "DoomKitten",
            item = "Doomkitten's Molar", qty = 20 },
        { map = "infernalarena", monster = "Deadly Duo",
            item = "Deadly Duo's Decayed Denture", qty = 10 },
        { run = ensureVoiceMaw },
        { run = ensureToothFang },
    })) then return false end
    print("VerusDoomKnight: quest 9418 complete")

    -- Necrotic Blade (9414, level 80): the five items are
    -- ensured as steps, the way Skua ensures them before
    -- completing the quest, and drawn into the bag last.
    if not stop(Class.runQuest(9414, {
        { run = function() return SRoD.getShadowReaperOfDoom() end },
        { run = function() return OriginalHelm.getOriginalHelm() end },
        { run = function() return ArchDoomKnight.getArchDoomKnightHelm() end },
        { run = function()
            return ensureMerge(TerminaMerge, "Dragonlord of Evil")
        end },
        { run = function()
            return ensureMerge(DoomPirateHaul, "DoomTech DoomKnight")
        end },
        { run = ensureNecroticItemsInBag },
    })) then return false end
    print("VerusDoomKnight: quest 9414 complete")

    -- Unleash Doom (9419, level 75): the million-count farm.
    if not stop(Class.runQuest(9419, {
        { map = "citadelruins", monster = "Inquisitor Hobo",
            item = "Inquisitor Bones", qty = 1000000 },
        { map = "deltavcore", monster = "Pistol Guard",
            item = "Refined Metal", qty = 1000000 },
        { map = "etherwardes", monster = "Earth Dragon Warrior",
            item = "Dragon Skin", qty = 1000000 },
        { map = "necrocavern", monster = "Chaos Vordred",
            item = "PaladinSlayer's Skull", qty = 100000 },
    })) then return false end
    print("VerusDoomKnight: quest 9419 complete")

    local bought, buyErr = Shared.buyAndWait(CLASS_SHOP, CLASS_MAP, CLASS, 1)
    if not stop(bought, buyErr) then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("VerusDoomKnight: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS,
        { label = "VerusDoomKnight" }) then
        return false, "Verus DoomKnight acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getVerusDoomKnight

function M.main()
    -- stop() above already logged any failure.
    local ok = M.getVerusDoomKnight({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    return ok
end

if IS_MAIN then
    M.main()
end

return M
