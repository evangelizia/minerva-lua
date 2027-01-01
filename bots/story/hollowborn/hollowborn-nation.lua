--- name: Hollowborn Nation
--- keywords: hollowborn nation, hollowborn archfiend, hollowborn, nation, nulgath, lae, hollowdeep, story, questline, in the fiends shadow, fiends purgatory, muddled past, tug and pull, roles unreversed
--- select[In the Fiend's Shadow reward]: Hollowborn Void Sword, Hollowborn Soulreaper of Nulgath, Hollowborn Void of Nulgath, Hollowborn Void Horns, Hollowborn Void Helm
--- select[Fiend's Purgatory reward]: Hollowborn Ungodly Reavers of Nulgath, Hollowborn Phoenix Blade of Nulgath, Hollowborn Overfiend Blade of Nulgath, Hollowborn DragonBlade of Nulgath
--- select[Muddled Past reward]: Hollowborn Legacy of Nulgath, Hollowborn Legacy of Nulgath Hood, Hollowborn Cloak of Nulgath, Hollowborn Spear of Nulgath, Hollowborn Fiend Cloak of Nulgath, Hollowborn Oblivion Blade Battle Pet
--- select[Tug and Pull reward]: Hollowborn Metamorphosis of Nulgath, Hollowborn Archfiend, Hollowborn Nulgath Morph, Hollowborn Hand of Nulgath, Hollowborn Battlefiend of Nulgath, Hollowborn Shadows of the Oversoul, Hollowborn Archfiend Runes
--- select[Roles Unreversed reward]: Hollowborn Hood of Nulgath, Hollowborn Legacy of Nulgath Horns, Hollowborn Skull of Nulgath, Dual Hollowborn Spear of Nulgath, Dual Hollowborn Phoenix Blade of Nulgath, Dual Hollowborn Overfiend Blade of Nulgath, Dual Hollowborn DragonBlade of Nulgath, Dual Hollowborn Void Sword, Dual Hollowborn Soulreaper of Nulgath, Hollowborn Hands of Nulgath, Hollowborn Mini-Nulgath Battle Pet, Hollowborn Nulgath Larvae, Hollowborn Void Orb, Hollowborn Shadow Morph of the Oversoul

-- Hollowborn Nation, ported from Skua's
-- Hollowborn/HollowbornNation: quests 10789-10793 in hollowdeep, from
-- In the Fiend's Shadow through Roles Unreversed. The Orb quests
-- (10794-10798) are not part of this chain. Prerequisites come from
-- existing Nation, Hollowborn and merge modules instead of being
-- reimplemented. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "HollowbornNation"

local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local GoldFarm = require("bots.farm.gold-farm")
local Supplies = require("bots.farm.nation.supplies")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Dirtlickers = require("bots.farm.merges.dirtlickers")
local Yulgar = require("bots.farm.merges.yulgar-dual-wield")
local ENNH = require("bots.items.enchanted-nulgath-nation-house")
local Radiant = require("bots.items.boosted.radiant-goddess-of-war")
local NDW = require("bots.farm.nation.nulgath-demands-work")
local Roentgenium = require("bots.farm.nation.roentgenium-of-nulgath")

local IN_THE_FIENDS_SHADOW = 10789
local FIENDS_PURGATORY = 10790
local MUDDLED_PAST = 10791
local TUG_AND_PULL = 10792
local ROLES_UNREVERSED = 10793
local JUGGERNAUT = 837
local TWISTED = 765
local HOUSE_GUEST_QUEST = 5661
local FRESH_SOUL_QUEST = 7293

local BOSS = "Escherion"
local CONTRACT = "Lae's Hardcore Contract"
local VOID_SOUL = "Void Soul"
local CHAOTIC_TENTACLES = 16877
local HOUSE_GUEST = "Nulgath House Guest"
local OBLIVION_BLADE = "Hollowborn Oblivion Blade"
local SHADOW_LEGACY = "Shadow Legacy of Nulgath"

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function say(text)
    print(LABEL .. ": " .. text)
end

local function owned(item)
    return bot.inventory.owns(item)
end

local function experience(level)
    if (tonumber(bot.player.level) or 0) >= level then return true end
    say("farming experience to level " .. level)
    local ok, err = Leveling.farm(level)
    if not ok then return false, err end
    return true
end

local function ensureBagItem(item, qty)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    local _, bankErr = Shared.withdrawBank(item)
    if bot.inventory.count(item) >= qty then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(item)
        if not ok then
            return false, "could not unequip " .. tostring(item) .. ": "
                .. tostring(err)
        end
        local spent = 0
        while bot.inventory.count(item) < qty and spent < 5000 do
            spent = spent + bot.wait(100)
        end
    end
    if bot.inventory.count(item) >= qty then return true end
    local have = bot.inventory.count(item)
    return false, "only " .. have .. "/" .. qty .. " " .. tostring(item)
        .. " in the bag" .. (bankErr and (": " .. tostring(bankErr)) or "")
end

local function acceptQuest(id)
    local q = bot.quest(id)
    if q.isAccepted() then return q end
    return Shared.acceptQuest(id, { skip_once = true })
end

local function runQuest(id, farm, opts)
    opts = opts or {}
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if opts.skipCompleted ~= false and Shared.chainCompleted(q) then
        return true
    end
    local accepted, acceptErr = acceptQuest(id)
    if not accepted then
        if acceptErr then
            return false, "quest " .. id .. " did not accept: "
                .. tostring(acceptErr)
        end
        return true
    end
    if accepted.isAccepted and not accepted.isAccepted() then
        return false, "quest " .. id
            .. " accept did not stick (not accepted server-side)"
    end
    local ok, err = farm(accepted)
    if not ok then
        if accepted.isCompleted() or Shared.chainCompleted(accepted) then
            return true
        end
        return false, "quest " .. id .. " " .. tostring(err or "step failed")
    end
    local choice = opts.choice
    if choice == nil then choice = accepted.rewardChoice() end
    local turned, turnErr = Shared.turnIn(accepted, {
        choice = choice,
        register_rewards = true,
    })
    if not turned then
        if accepted.isCompleted() or Shared.chainCompleted(accepted) then
            return true
        end
        return false, "quest " .. id .. " turn-in failed: "
            .. tostring(turnErr)
    end
    local data = accepted.data()
    if data and data.slot and data.slot >= 0
        and not Shared.chainCompleted(accepted) then
        if not accepted.waitChain() then
            return false, "quest " .. id .. " did not advance its chain slot"
        end
    end
    return true
end

local function ensureMaterial(item, qty)
    qty = qty or 1
    if ensureBagItem(item, qty) then return true end
    local ok, err = Supplies.ensureMaterial(item, qty, BOSS)
    if not ok then return false, item .. ": " .. tostring(err) end
    return ensureBagItem(item, qty)
end

local function ensureTotem(qty)
    qty = qty or 1
    if ensureBagItem("Totem of Nulgath", qty) then return true end
    local ok, err = Totem.farm(qty, {})
    if not ok then
        return false, "Totem of Nulgath: " .. tostring(err)
    end
    return ensureBagItem("Totem of Nulgath", qty)
end

local function huntMonster(map, monster, item, qty, q)
    if ensureBagItem(item, qty) then return true end
    local ok, err = Shared.huntMonster(map, monster, item, qty, {
        timeout = false,
        quest = q,
    })
    if not ok then return false, tostring(item) .. ": " .. tostring(err) end
    return ensureBagItem(item, qty)
end

local function huntCell(map, cell, pad, monster, item, qty, q)
    if ensureBagItem(item, qty) then return true end
    local ok, err = Shared.huntInCell(map, cell, pad, monster, item, qty, {
        timeout = false,
        quest = q,
    })
    if not ok then return false, tostring(item) .. ": " .. tostring(err) end
    return ensureBagItem(item, qty)
end

local function ensureContract()
    if owned(CONTRACT) then return ensureBagItem(CONTRACT, 1) end
    local ok, err = Radiant.ensureHardcoreContract()
    if not ok then return false, CONTRACT .. ": " .. tostring(err) end
    return ensureBagItem(CONTRACT, 1)
end

local function farmInTheFiendsShadow(q)
    local ok, err = huntMonster("lair", "Onyx Lava Dragon",
        "Phoenix Blade", 1, q)
    if not ok then return false, err end
    ok, err = huntCell("stormtemple", "r16", "Left", nil,
        CHAOTIC_TENTACLES, 1, q)
    if not ok then return false, err end
    ok, err = ensureTotem(1)
    if not ok then return false, err end
    return huntCell("shadowrealm", "r9", "Left", nil, "Hollow Soul", 50, q)
end

local function ensureVoidSoul(qty)
    if ensureBagItem(VOID_SOUL, qty) then return true end
    local choice = input("In the Fiend's Shadow reward",
        "Hollowborn Void Sword")
    while bot.inventory.count(VOID_SOUL) < qty do
        local ok, err = runQuest(IN_THE_FIENDS_SHADOW,
            farmInTheFiendsShadow, {
                skipCompleted = false,
                choice = choice,
            })
        if not ok then return false, err end
        say(VOID_SOUL .. " " .. bot.inventory.count(VOID_SOUL)
            .. "/" .. qty)
    end
    return true
end

local function ensureTwisted(item)
    if owned(item) then return ensureBagItem(item, 1) end
    local q, acceptErr = acceptQuest(TWISTED)
    if not q then
        return false, "quest " .. TWISTED .. " did not accept: "
            .. tostring(acceptErr)
    end
    local ok, err = ensureTotem(3)
    if not ok then return false, err end
    ok, err = huntMonster("underworld", "Skull Warrior",
        "Skull Warrior Rune", 1, q)
    if not ok then return false, err end
    local turned, turnErr = Shared.turnIn(q, {
        choice = item,
        register_rewards = true,
    })
    if not turned then
        return false, "quest " .. TWISTED .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not owned(item) and not Shared.waitFor(item, 1, { timeout = 10000 }) then
        return false, item .. " did not arrive after quest " .. TWISTED
    end
    return ensureBagItem(item, 1)
end

local function ensureJuggernaut(item)
    if owned(item) then return ensureBagItem(item, 1) end
    local ok, err = Uni13.farmUni13(1, {})
    if not ok then return false, "Unidentified 13: " .. tostring(err) end
    for _, need in ipairs({
        { "Diamond of Nulgath", 13 },
        { "Dark Crystal Shard", 50 },
        { "Tainted Gem", 50 },
        { "Voucher of Nulgath (non-mem)", 1 },
        { "Gem of Nulgath", 20 },
    }) do
        ok, err = ensureMaterial(need[1], need[2])
        if not ok then return false, err end
    end
    ok, err = ensureTotem(3)
    if not ok then return false, err end
    local q, acceptErr = acceptQuest(JUGGERNAUT)
    if not q then
        return false, "quest " .. JUGGERNAUT .. " did not accept: "
            .. tostring(acceptErr)
    end
    ok, err = huntMonster("underworld", "Undead Bruiser",
        "Undead Bruiser Rune", 1, q)
    if not ok then return false, err end
    local turned, turnErr = Shared.turnIn(q, {
        choice = item,
        register_rewards = true,
    })
    if not turned then
        return false, "quest " .. JUGGERNAUT .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not owned(item) and not Shared.waitFor(item, 1, { timeout = 10000 }) then
        return false, item .. " did not arrive after quest " .. JUGGERNAUT
    end
    return ensureBagItem(item, 1)
end

local function preparePurgatory()
    for _, item in ipairs({
        "DragonFire of Nulgath",
        "Crimson Plate of Nulgath",
        "Crimson Face Plate of Nulgath",
    }) do
        local ok, err = ensureTwisted(item)
        if not ok then return false, err end
    end
    for _, item in ipairs({
        "Crystal Phoenix Blade of Nulgath",
        "Ungodly Reavers of Nulgath",
        "Overfiend Blade of Nulgath",
        "Dark Makai of Nulgath",
    }) do
        local ok, err = ensureJuggernaut(item)
        if not ok then return false, err end
    end
    return true
end

local function farmPurgatory(q)
    local ok, err = huntMonster("deleuzetundra", "Blighted Zubami",
        "Blighted Zubami Badge", 1, q)
    if not ok then return false, err end
    ok, err = huntMonster("voidsalek", "Salek Sprayer",
        "Spoil of Salek", 1, q)
    if not ok then return false, err end
    return huntMonster("voidnerfkitten", "Sarah the Nerfkitten",
        "Sarah's Souvenir", 1, q)
end

local function preparePurgatoryHunt(q)
    local ok, err = Shared.updateChain(10030)
    if not ok then
        say("could not advance chain 10030: " .. tostring(err))
    end
    return farmPurgatory(q)
end

local function ensureOblivionBlade()
    if owned(OBLIVION_BLADE) then return ensureBagItem(OBLIVION_BLADE, 1) end
    say("farming " .. OBLIVION_BLADE .. " (quest 7294)")
    local ok, err = Yulgar.farmIngredient(OBLIVION_BLADE, 1)
    if not ok then
        return false, OBLIVION_BLADE .. ": " .. tostring(err)
    end
    return ensureBagItem(OBLIVION_BLADE, 1)
end

local function ensureFiendCloak()
    local item = "Fiend Cloak of Nulgath"
    if owned(item) then return ensureBagItem(item, 1) end
    local gold = tonumber(engine.player.gold) or 0
    if gold < 500000 then
        local ok, err = GoldFarm.farm(500000)
        if not ok then
            return false, "gold farm stopped short of 500,000: "
                .. tostring(err)
        end
    end
    local ok, err = Shared.buyAndWait(68, "tercessuinotlim", item, 1)
    if not ok then
        return false, item .. " buy failed: " .. tostring(err)
    end
    return ensureBagItem(item, 1)
end

local function ensureShadowLegacy()
    if owned(SHADOW_LEGACY) then return ensureBagItem(SHADOW_LEGACY, 1) end
    say("merging " .. SHADOW_LEGACY .. " (Dirtlickers)")
    local ok, err = Dirtlickers.buy(SHADOW_LEGACY, 1)
    if not ok then
        return false, SHADOW_LEGACY .. ": " .. tostring(err)
    end
    return ensureBagItem(SHADOW_LEGACY, 1)
end

local function farmMuddledPast(q)
    local ok, err = ensureVoidSoul(50)
    if not ok then return false, err end
    ok, err = ensureMaterial("Tainted Gem", 350)
    if not ok then return false, err end
    ok, err = ensureMaterial("Dark Crystal Shard", 150)
    if not ok then return false, err end
    ok, err = ensureMaterial("Diamond of Nulgath", 700)
    if not ok then return false, err end
    ok, err = ensureMaterial("Gem of Nulgath", 150)
    if not ok then return false, err end
    ok, err = ensureShadowLegacy()
    if not ok then return false, err end
    return ensureFiendCloak()
end

local function ensureHouseGuest()
    if owned(HOUSE_GUEST) then return true end
    local ok, err = ENNH.getENNH({ boss = BOSS })
    if not ok then
        return false, "Enchanted Nulgath Nation House: " .. tostring(err)
    end
    ok, err = ensureBagItem("Unidentified 4", 1)
    if not ok then
        say("spinning Supplies for Unidentified 4")
        local spun, spinErr = Supplies.spinFor("Unidentified 4", 1, BOSS)
        if not spun then
            return false, "Unidentified 4: " .. tostring(spinErr)
        end
        local bagged, bagErr = ensureBagItem("Unidentified 4", 1)
        if not bagged then return false, bagErr end
    end
    for _, need in ipairs({
        { "Tainted Gem", 1 },
        { "Dark Crystal Shard", 1 },
        { "Gem of Nulgath", 1 },
        { "Essence of Nulgath", 1 },
    }) do
        ok, err = ensureMaterial(need[1], need[2])
        if not ok then return false, err end
    end
    local q, acceptErr = acceptQuest(HOUSE_GUEST_QUEST)
    if not q then
        return false, "quest " .. HOUSE_GUEST_QUEST .. " did not accept: "
            .. tostring(acceptErr)
    end
    local turned, turnErr = Shared.turnIn(q, {
        register_rewards = true,
        wait_rewards = false,
    })
    if not turned then
        return false, "quest " .. HOUSE_GUEST_QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    local spent = 0
    while not owned(HOUSE_GUEST) and spent < 10000 do
        spent = spent + bot.wait(250)
    end
    if not owned(HOUSE_GUEST) then
        return false, HOUSE_GUEST .. " did not arrive after quest "
            .. HOUSE_GUEST_QUEST
    end
    return true
end

local function prepareTugAndPull()
    local ok, err = ensureHouseGuest()
    if not ok then return false, err end
    ok, err = ensureJuggernaut("Battlefiend Blade of Nulgath")
    if not ok then return false, err end
    return ensureJuggernaut("Nulgath Armor")
end

local function farmTugAndPull(q)
    local ok, err = ensureVoidSoul(100)
    if not ok then return false, err end
    ok, err = ensureBagItem("Archfiend Essence Fragment", 4)
    if not ok then
        ok, err = NDW.quest({ "Archfiend Essence Fragment" }, 4)
        if not ok then
            return false, "Archfiend Essence Fragment: " .. tostring(err)
        end
    end
    ok, err = ensureBagItem("Archfiend Essence Fragment", 4)
    if not ok then return false, err end
    ok, err = huntCell("tercessuinotlim", "Boss2", "Right", "Nulgath",
        "The Mortal Coil", 1, q)
    if not ok then return false, err end
    ok, err = Roentgenium.farm(8, { boss = BOSS })
    if not ok then
        return false, "Roentgenium of Nulgath: " .. tostring(err)
    end
    return ensureBagItem("Roentgenium of Nulgath", 8)
end

local function farmRolesUnreversed()
    if ensureBagItem("Fresh Soul", 50)
        and ensureBagItem("Unidentified 36", 5) then
        return true
    end
    local ok, err = experience(50)
    if not ok then return false, err end
    while bot.inventory.count("Fresh Soul") < 50
        or bot.inventory.count("Unidentified 36") < 5 do
        local q, acceptErr = acceptQuest(FRESH_SOUL_QUEST)
        if not q then
            return false, "quest " .. FRESH_SOUL_QUEST
                .. " did not accept: " .. tostring(acceptErr)
        end
        local hunted, huntErr = Shared.huntMonster("citadel",
            "Inquisitor Guard", "Fresh Soul?", 10, {
                timeout = false,
                quest = q,
            })
        if not hunted then
            return false, "Fresh Soul? hunt failed: " .. tostring(huntErr)
        end
        local turned, turnErr = Shared.turnIn(q, {
            register_rewards = true,
        })
        if not turned then
            return false, "quest " .. FRESH_SOUL_QUEST
                .. " turn-in failed: " .. tostring(turnErr)
        end
    end
    ok, err = ensureBagItem("Fresh Soul", 50)
    if not ok then return false, err end
    return ensureBagItem("Unidentified 36", 5)
end

local function acquire()
    if Shared.chainCompleted(bot.quest(ROLES_UNREVERSED)) then
        say("already complete")
        return true
    end

    local ok, err = experience(85)
    if not ok then return false, err end
    ok, err = ensureContract()
    if not ok then return false, err end

    if not Shared.chainCompleted(bot.quest(IN_THE_FIENDS_SHADOW)) then
        say("quest " .. IN_THE_FIENDS_SHADOW .. " In the Fiend's Shadow")
        ok, err = runQuest(IN_THE_FIENDS_SHADOW, farmInTheFiendsShadow, {
            choice = input("In the Fiend's Shadow reward",
                "Hollowborn Void Sword"),
        })
        if not ok then return false, err end
    end

    if not Shared.chainCompleted(bot.quest(FIENDS_PURGATORY)) then
        say("preparing Fiend's Purgatory requirements")
        ok, err = preparePurgatory()
        if not ok then return false, err end
        say("quest " .. FIENDS_PURGATORY .. " Fiend's Purgatory")
        ok, err = runQuest(FIENDS_PURGATORY, preparePurgatoryHunt, {
            choice = input("Fiend's Purgatory reward",
                "Hollowborn Ungodly Reavers of Nulgath"),
        })
        if not ok then return false, err end
    end

    if not Shared.chainCompleted(bot.quest(MUDDLED_PAST)) then
        say("preparing Muddled Past requirements")
        ok, err = ensureOblivionBlade()
        if not ok then return false, err end
        say("quest " .. MUDDLED_PAST .. " Muddled Past")
        ok, err = runQuest(MUDDLED_PAST, farmMuddledPast, {
            choice = input("Muddled Past reward",
                "Hollowborn Legacy of Nulgath"),
        })
        if not ok then return false, err end
    end

    if not Shared.chainCompleted(bot.quest(TUG_AND_PULL)) then
        ok, err = experience(95)
        if not ok then return false, err end
        say("preparing Tug and Pull requirements")
        ok, err = prepareTugAndPull()
        if not ok then return false, err end
        say("quest " .. TUG_AND_PULL .. " Tug and Pull")
        ok, err = runQuest(TUG_AND_PULL, farmTugAndPull, {
            choice = input("Tug and Pull reward",
                "Hollowborn Metamorphosis of Nulgath"),
        })
        if not ok then return false, err end
    end

    if not Shared.chainCompleted(bot.quest(ROLES_UNREVERSED)) then
        say("quest " .. ROLES_UNREVERSED .. " Roles Unreversed")
        ok, err = runQuest(ROLES_UNREVERSED, farmRolesUnreversed, {
            choice = input("Roles Unreversed reward",
                "Hollowborn Hood of Nulgath"),
        })
        if not ok then return false, err end
    end

    say("complete")
    return true
end

M.acquire = acquire
M.getHollowbornNation = acquire

function M.main()
    local ok, err = acquire()
    if not ok then
        say(tostring(err))
        say("not complete")
        return false
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
