--- name: Yami no Ronin Class
--- keywords: yami no ronin, ynr, class, yokai sword scroll, blademaster sword scroll, folded steel, shadow katana blade, meditation, legion
--- select[Rank up to 10]: Yes, No

-- Yami no Ronin class unlock (Legion path), ported from
-- Legion/YamiNoRonin/CoreYnR.cs (GetYnR) in refs/skua-scripts:
-- accept quest 7408, farm its two turn-ins (Blademaster Sword
-- Scroll and Yokai Sword Scroll), turn in for the class (item
-- 53841), and rank it to 10. Cross-checked against the wiki
-- (tools/aqw-wiki: Yami no Ronin (Class), Shadow Katana Blade,
-- Platinum Paragon Medal): the Shadow Katana Blade merges Yami
-- x10, Folded Steel and Platinum Paragon Medal x15 (1M gold
-- each, Yokai rank 10 required) in the SoulForge shop.
--
-- Skua picks Legion vs Non-Legion variants per method from
-- quest 793 (Fail to the King, the Legion enlist chain). Only
-- the Legion path is ported: the Non-Legion Blademaster route
-- needs DagePvP, which has no Lua port yet. This script stops
-- with that reason when 793 is not complete, instead of farming
-- 17,500 tokens into the wrong variant.
--
-- Reused instead of reimplemented: the Dark Ally story chapter
-- (bots/story/shadows-of-war/12-dark-ally) the way Skua calls
-- SOW.DarkAlly, the Legion Token farm (bots/farm/legion/legion-token,
-- which joins the Legion), SwordMaster (bots/class/sword-master)
-- for the Meditation fallback, SoulForge Hammer
-- (bots/items/soulforge-hammer) for SoulForge shop access, the
-- Yokai reputation farm (bots/rep/yokai), the gold farm
-- (bots/farm/gold-farm) for the Platinum Paragon Medals, merge
-- buys (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class). Solo/Farm swaps call Class.useSet
-- from MISC -> SETS (unset roles keep the equipped class).
--
-- M.getYamiNoRonin(opts) is exported for scripts that need the
-- class (the Praxis forge enhancement unlock); opts.rankUp
-- (default true) ranks it to 10 after buying, and also ranks an
-- already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local LegionToken = require("bots.farm.legion.legion-token")
local RankUp = require("bots.farm.rank-up-class")
local SwordMaster = require("bots.class.sword-master")
local SoulForgeHammer = require("bots.items.soulforge-hammer")
local GoldFarm = require("bots.farm.gold-farm")
local YokaiRep = require("bots.rep.yokai")
local DarkAlly = require("bots.story.shadows-of-war.12-dark-ally")

local LABEL = "Yami no Ronin"
local CLASS = "Yami no Ronin"
local CLASS_ITEM = 53841
local FINAL_QUEST = 7408
local LEGION_GATE = 793

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function total(item)
    bot.inventory.ensureBank()
    return bot.inventory.count(item)
        + bot.inventory.count(item, "bank")
        + bot.inventory.count(item, "house")
end

local function runQuest(id, steps, opts)
    opts = opts or {}
    if opts.skipCompleted == nil then opts.skipCompleted = false end
    if opts.register_rewards == nil then opts.register_rewards = true end
    return Class.runQuest(id, steps, opts)
end

-- A synced lib predating Class.useSet has no swap to make; skip it there.
local function useSet(role)
    if Class.useSet then return Class.useSet(role) end
end

local function ensureBoneSigil()
    if Shared.ensureBag("Bone Sigil", 1) then return true end
    local ok, err = runQuest(6739, {
        { map = "legionarena", monster = "Legion Gladiator",
            item = "Legion Grunt Defeated", qty = 5 },
    })
    if not ok then return false, err end
    return Shared.ensureBag("Bone Sigil", 1)
end

-- Meditation (7411-7414) branches on the class owned: LT/AC
-- BladeMaster, AC SwordMaster, else farm the LT SwordMaster.
local function ensureMeditation()
    if Shared.ensureBag("Meditation", 1) then return true end
    local className, questId
    if bot.inventory.owns(22933) then
        className, questId = "BladeMaster", 7412
    elseif bot.inventory.owns(22859) then
        className, questId = "BladeMaster", 7411
    elseif bot.inventory.owns(53836) then
        className, questId = "SwordMaster", 7413
    else
        local ok, err = SwordMaster.getSwordMaster()
        if not ok then return false, err end
        className, questId = "SwordMaster", 7414
    end
    if not RankUp.rankUpClass(className, { label = LABEL }) then
        return false, className .. " rank 10 not reached for Meditation"
    end
    local ok, err = runQuest(questId, {
        { run = ensureBoneSigil },
    })
    if not ok then return false, err end
    return Shared.ensureBag("Meditation", 1)
end

local function ensureBlademasterScroll()
    if Shared.ensureBag("Blademaster Sword Scroll", 1) then return true end
    print(LABEL .. ": farming Blademaster Sword Scroll (Legion path)")
    useSet("solo")
    local ok, err = runQuest(7443, {
        { map = "frozenlair", cell = "r3", pad = "Left",
          monster = "Legion Lich Lord", item = "Sapphire Orb", qty = 13 },
        { run = function()
            if LegionToken.main(17500) then return true end
            return false, "Legion Token farm failed"
        end },
        { map = "judgement", cell = "r10a", pad = "Spawn",
          monster = "Ultra Aeacus", item = "Aeacus Empowered", qty = 50 },
        { run = ensureMeditation },
    })
    if not ok then return false, err end
    return Shared.ensureBag("Blademaster Sword Scroll", 1)
end

local function ensureYami(quant)
    local stalls = 0
    useSet("farm")
    while total("Yami") < quant do
        bot.drop.add("Yami")
        local ok, err = runQuest(7409, {
            { map = "darkally", cell = "r2", pad = "Left",
              item = "Dark Wisp", qty = 444 },
        })
        if not ok then return false, err end
        Shared.ensureBag("Yami", total("Yami"))
        if total("Yami") < quant then
            stalls = stalls + 1
            if stalls >= 3 then
                return false, "Yami did not reach " .. quant
            end
        else
            stalls = 0
        end
    end
    return true
end

local function ensureFlameForgedMetal(quant)
    local stalls = 0
    while total("Flame-Forged Metal") < quant do
        local ok, err = runQuest(6975, {
            { map = "underworld", monster = "Frozen Pyromancer",
                item = "Stolen Flame", qty = 1 },
        })
        if not ok then return false, err end
        if total("Flame-Forged Metal") < quant then
            stalls = stalls + 1
            if stalls >= 3 then
                return false, "Flame-Forged Metal did not reach " .. quant
            end
        else
            stalls = 0
        end
    end
    return true
end

local function ensureObsidianRocks()
    if Shared.ensureBag("Obsidian Rock", 108) then return true end
    local ok, err = SoulForgeHammer.getSoulForgeHammer()
    if not ok then return false, err end
    if not LegionToken.main(220) then
        return false, "Legion Token farm failed"
    end
    return Shared.buyAndWait(577, "underworld", "Obsidian Rock", 108)
end

local function ensureFoldedSteel()
    if Shared.ensureBag("Folded Steel", 1) then return true end
    print(LABEL .. ": farming Folded Steel")
    useSet("solo")
    local ok, err = runQuest(7444, {
        { map = "fotia", monster = "Amia the Cult Leader",
            item = "Eternity Flame", qty = 1 },
        { map = "shadowfortress", monster = "Jaaku",
            item = "Shadow Katana Blueprint", qty = 1 },
        { run = ensureObsidianRocks },
        { run = function() return ensureFlameForgedMetal(13) end },
        { map = "doomvaultb", cell = "r26", pad = "Left",
          monster = "Undead Raxgore", item = "Weapon Imprint", qty = 15 },
    })
    if not ok then return false, err end
    return Shared.ensureBag("Folded Steel", 1)
end

local function ensureShadowBlade()
    if Shared.ensureBag("Shadow Blade Katana", 1) then return true end
    local ok, err = ensureYami(10)
    if not ok then return false, err end
    ok, err = ensureFoldedSteel()
    if not ok then return false, err end
    ok, err = SoulForgeHammer.getSoulForgeHammer()
    if not ok then return false, err end
    if (bot.player.gold or 0) < 15000000 then
        if not GoldFarm.farm(15000000) then
            return false, "15,000,000 gold not reached for Platinum Paragon Medals"
        end
    end
    ok, err = Shared.buyAndWait(238, "underworld", "Platinum Paragon Medal", 15)
    if not ok then return false, err end
    if bot.faction("Yokai").rank < 10 then
        if not YokaiRep.main(10) then
            return false, "Yokai rank 10 not reached"
        end
    end
    return Shared.buyAndWait(577, "underworld", "Shadow Blade Katana", 1)
end

local function ensureYokaiScroll()
    if Shared.ensureBag("Yokai Sword Scroll", 1) then return true end
    print(LABEL .. ": farming Yokai Sword Scroll")
    useSet("farm")
    local ok, err = runQuest(7445, {
        { map = "shadowfortress", cell = "r12", pad = "Top",
          item = "Perfect Orochi Scales", qty = 888 },
        { map = "shadowrealmpast", cell = "Enter", pad = "Spawn",
          item = "Darkened Essence", qty = 600 },
        { run = function()
            return Shared.buyAndWait(131, "akiba", "Oni Skull Charm", 1)
        end },
        { run = ensureShadowBlade },
    }, { choice = "Yokai Sword Scroll" })
    if not ok then return false, err end
    return Shared.ensureBag("Yokai Sword Scroll", 1)
end

function M.getYamiNoRonin(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if bot.inventory.owns(CLASS_ITEM) then
        print(LABEL .. ": already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
            return false, "Yami no Ronin owned but rank 10 not reached"
        end
        return true
    end

    if not Shared.chainCompleted(bot.quest(LEGION_GATE)) then
        return false, "Legion enlist chain (789-793) not complete; the "
            .. "Non-Legion variant is not ported yet (it needs the "
            .. "DagePvP farm). Join the Legion first (bots/join-legion), "
            .. "then rerun"
    end

    local called, result, callErr = pcall(DarkAlly.main)
    if not called then
        return false, "Dark Ally story: " .. tostring(result)
    end
    if result == false then
        return false, "Dark Ally story: " .. tostring(callErr)
    end

    local ok, err = runQuest(FINAL_QUEST, {
        { run = ensureBlademasterScroll },
        { run = ensureYokaiScroll },
    })
    if not ok then return false, err end
    if not bot.inventory.owns(CLASS_ITEM) then
        return false, "the class did not arrive after turn-in"
    end
    print(LABEL .. ": acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
        return false, "Yami no Ronin acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getYamiNoRonin

-- Exported for Praxis (bots/enhancement/00-unlock-forge-enchantment),
-- which needs 3 Yami for quest 9171.
M.ensureYami = ensureYami
M.ensureBlademasterScroll = ensureBlademasterScroll

function M.main()
    local ok, err = M.getYamiNoRonin({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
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
