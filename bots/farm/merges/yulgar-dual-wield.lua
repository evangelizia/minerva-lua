--- name: Yulgar's Dual Wield Merge
--- keywords: yulgar, dual wield, merge, nostalgiaquest, weapon reflection, dual default sword, dual bloodrivers, dual unarmed, dual frostbite, dual dragonblade of nulgath, dual shadowreapers of doom
--- select[Item]: Dual Default Sword, Dual Boom Went The Dynamite, Dual TheWicked, Dual Oblivion of Nulgath Maces, Dual Overlord's DoomBlade, Dual Blessed Coffee Cup, Dual Party Slasher Birthday Sword, Dual Rapier of Skulls, Dual Unarmed, Dual Frostbite, Dual Rocks, Dual Phoenix Blade of Nulgath, Dual Shadow Spear of Nulgath, Dual Guardian of Virtue, Dual Leviasea Sword, Dual Iron Dreadsaw, Dual Blood Axe Of Destruction, Dual PainSaw of Eidolon, Dual Hanzamune Dragon Koi Blade, Dual Ugly Stick, Dual Balrog Blade, Dual Legendary Magma Sword, Dual Dragon Saw, Dual Overfiend Blade of Nulgath, Dual Bone Sword, Dual Honor Guard's Blade, Dual Ceremonial Legion Blade, Dual Alteon's Pride, Dual Ddog Sea Serpent Sword, Dual Eternity Blade, Dual Blinding Light of Destiny, Dual Crystal Claymore, Dual Dark Crystal Claymore, Dual Soulreaper of Nulgath, Dual Grumpy Warhammer, Dual Crystal Phoenix Blade of Nulgath, Dual Maximillian's Whip, Dual Pencil of Endless Scribbles, Dual WarpForce War Shovel 20K, Dual Godly Mace of the Ancients, Dual Mace of the Grand Inquisitor, Dual KneeCappers, Dual Morning Stars, Dual Axe of the Black Knight, Dual Cruel Axe of Midnight, Dual Platinum Axe of Destiny, Dual Star Sword, Dual Big 100K, Dual Blister's Chainsaw 08, Dual Golden Phoenix Sword, Dual Hydra Blades, Dual Crusader Sword, Dual Bloodrivers, Dual Star Sword Breaker, Dual ReignBringers, Dual Balor's Cruelty, Dual Iron Spears, Dual Undead Plague Spear, Dual Mighty Sword Of The Dragons, Dual Necrotic Swords of Doom, Dual Burning Blades Of Abezeth, Dual Blades of Awe, Dual Abaddon's Terrors, Dual Krom's Brutalities, Phoenix Blades, Dual Burn it Down Staves, Dual Shadow Terror Axes, Dual DragonBlades of Nulgath, Dual ShadowReapers Of Doom, Cysero's Potatoes, Dual Kuro's Wrath, Dual Lilith Katana, Dual Mammoth Crusher Blade, Dual Light Prismatic Katana, Dual Corpse Maker of Nulgath, Dual Excavated Glaive: Sword, Dual Golden Blade of Fate, Dual Blade of Affliction, Dual Hex Blade of Nulgath, Dual Shadowworn, Dual Bane of Nulgath, Dual Hollowborn Oblivion Blade, Dual Loyalty Blade of the Nation, Dual Katana of Revontheus, Dual Risoluto, Dual Soul Terror Sword, Dual Fiendish Blood Blade, SpiritHunter Katanas
--- input[Quantity]: number, 1

-- Yulgar's Dual Wield Shop (1311 in nostalgiaquest), ported from
-- Other/MergeShops/YulgarsDualWieldMerge.cs. Costs come from the
-- shop row at runtime through lib.merge. Entering Nostalgia Quest
-- needs the Golden 8th Birthday Candle (shop 1317, Book of Lore);
-- the candle is bought from the current map, the way the wiki
-- describes the menu shop. Every merge costs one Weapon Reflection
-- (quest 5518) plus the original weapon.
--
-- Base weapons with existing ports reuse them: DragonBlade,
-- ShadowReaper, Golden Blade of Fate, Blade of Awe, Burning Blade
-- of Abezeth, Blinding Light of Destiny, Necrotic Sword of Doom,
-- the Dirtlickers merge (Overfiend Blade, Corpse Maker, Iron
-- Dreadsaw) and the Nulgath Diamond merge (Loyalty Blade).
-- SpiritHunter Katana rides its Bludrut quests (1693-1695) and the
-- SpiritHunter Shop; the Bludrut storyline itself is not run here, so
-- those quests must already be unlocked.
--
-- Some base weapons are rare, pseudo-rare, or come from retired
-- content. Those are only checked for ownership, as in Skua, and
-- the buy stops with a note instead of guessing.
--
-- The Dual Wield Drop Off shop (1312) is separate and not part of
-- this script.

local IS_MAIN = bot.isMain()

local LABEL = "YulgarDualWieldMerge"
local SHOP = 1311
local MAP = "nostalgiaquest"
local CANDLE = "Golden 8th Birthday Candle"
local CANDLE_SHOP = 1317

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Larvae = require("bots.farm.nation.nulgath-larvae")
local ArchfiendsFavor = require("bots.farm.nation.archfiends-favor")
local LegionToken = require("bots.farm.legion.legion-token")
local GoodRep = require("bots.rep.good")
local Leveling = require("bots.farm.leveling")
local GoldFarm = require("bots.farm.gold-farm")
local ArchfiendOrbs = require("bots.items.archfiend-enchanted-orbs")
local GoldenBlade = require("bots.items.golden-blade-of-fate")
local BladeOfAwe = require("bots.items.boosted.blade-of-awe")
local BlindingLight = require("bots.items.boosted.blinding-light-of-destiny")
local BurningBlade = require("bots.items.boosted.burning-blade-of-abezeth")
local DragonBlade = require("bots.items.boosted.dragonblade-of-nulgath")
local ShadowReaper = require("bots.items.boosted.shadow-reaper-of-doom")
local NecroticSword = require("bots.items.boosted.necrotic-sword-of-doom")
local Dirtlickers = require("bots.farm.merges.dirtlickers")
local NulgathDiamond = require("bots.farm.merges.nulgath-diamond")
local SwagToken = require("bots.farm.materials.super-fan-swag-token")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

-- Draws banked copies into the bag first, since a merge spends from
-- the bag and then the house, and most item modules only look at the
-- bag once they decide to farm.
local function have(item, quant)
    quant = math.max(1, math.floor(tonumber(quant) or 1))
    if owned(item) >= quant then return true end
    local ok = Shared.ensureBag(item, quant)
    return ok or owned(item) >= quant
end

local function isMember()
    return engine.player.upgraded == true
end

local function memberRequired(item)
    if isMember() then return true end
    print(LABEL .. ": " .. item .. " requires Membership")
    return false
end

local function rareIngredient(name, quant)
    if have(name, quant) then return true end
    print(LABEL .. ": " .. name
        .. " is rare or no longer obtainable and you do not own it")
    return false
end

local function moduleFarm(module, method, arg)
    local fn = method and module[method] or module
    return function(item, quant)
        if have(item, quant) then return true end
        local called, ok, err = pcall(fn, arg)
        if not called then return false, tostring(ok) end
        if ok == false then return false, err or (item .. " not acquired") end
        if not have(item, quant) then
            return false, item .. " was not acquired"
        end
        return true
    end
end

local function huntFarm(map, monster, opts)
    return function(item, quant)
        if have(item, quant) then return true end
        bot.drop.add(item)
        local ok, err = Shared.huntMonster(map, monster, item, quant,
            opts or { timeout = false })
        if not ok then return false, err end
        return true
    end
end

local function memberHuntFarm(map, monster, opts)
    return function(item, quant)
        if have(item, quant) then return true end
        if not memberRequired(item) then return false end
        return huntFarm(map, monster, opts)(item, quant)
    end
end

local function menuBuy(shopId)
    return function(item, quant)
        if have(item, quant) then return true end
        local ok, err = Shared.buyAndWait(shopId, bot.player.map or "battleon",
            item, quant - owned(item))
        if not ok then return false, err end
        return have(item, quant) or true
    end
end

local function buyFarm(shopId, map)
    return function(item, quant)
        if have(item, quant) then return true end
        local ok, err = Shared.buyAndWait(shopId, map, item,
            quant - owned(item))
        if not ok then return false, err end
        return have(item, quant) or true
    end
end

local function memberBuy(shopId, map)
    return function(item, quant)
        if have(item, quant) then return true end
        if not memberRequired(item) then return false end
        return buyFarm(shopId, map)(item, quant)
    end
end

local function achievement(field, index)
    if type(engine.achievement) ~= "function" then return false end
    return engine.achievement(field, index) == 1
end

local function ensureCandle()
    if bot.inventory.count(CANDLE) >= 1 then return true end
    if Shared.ensureBag(CANDLE, 1) then return true end
    print(LABEL .. ": buying " .. CANDLE .. " from shop " .. CANDLE_SHOP)
    local ok, err = Shared.buyAndWait(CANDLE_SHOP, bot.player.map or "battleon",
        CANDLE, 1)
    if not ok then
        print(LABEL .. ": could not buy " .. CANDLE .. ": " .. tostring(err))
    end
    if bot.inventory.count(CANDLE) < 1 then
        print(LABEL .. ": " .. CANDLE .. " is missing; the account may not"
            .. " have the 8 Years Played badge, or the Book of Lore shop"
            .. " is unavailable")
        return false
    end
    return true
end

local function prerequisites()
    return ensureCandle()
end

-- Repeats one quest until the reward reaches quant. Steps are hunt tables
-- or { run = function(q) ... end }.
local function farmQuest(questId, item, quant, steps, opts)
    opts = opts or {}
    if have(item, quant) then return true end
    if opts.member and not memberRequired(item) then return false end
    bot.drop.add(item)
    while owned(item) < quant do
        local q, err = Shared.acceptQuest(questId, { skip_once = opts.skipOnce })
        if not q then
            if err then
                return false, "quest " .. questId .. " did not accept: "
                    .. tostring(err)
            end
            return owned(item) >= quant
        end
        for _, step in ipairs(steps or {}) do
            local ok, stepErr
            if step.run then
                ok, stepErr = step.run(q)
            else
                ok, stepErr = Shared.huntItem(step.map, step,
                    { timeout = false, quest = q })
            end
            if not ok then return false, stepErr end
        end
        local turned, turnErr = Shared.turnIn(q, {
            choice = opts.choice, register_rewards = true })
        if not turned then
            return false, "quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr)
        end
        local waitMs = opts.waitMs or (opts.roll and 1000 or 10000)
        if not Shared.waitFor(item, owned(item) + 1, { timeout = waitMs })
            and owned(item) < quant then
            -- Roll rewards can miss: keep going while the quest is
            -- repeatable, and let the outer quant loop decide.
            if opts.roll then
                bot.wait(250)
            else
                return false, item .. " did not arrive after quest " .. questId
            end
        end
    end
    return true
end

local function leeryContract(item, quant)
    if have(item, quant) then return true end
    bot.drop.add(item)
    while owned(item) < quant do
        local ok, err = Uni13.farmUni13(1)
        if not ok then return false, err end
        local q, acceptErr = Shared.acceptQuest(554)
        if not q then
            return false, "quest 554 did not accept: " .. tostring(acceptErr)
        end
        ok, err = Shared.huntMonster("evilwarnul", "Undead Legend",
            "Undead Legend Rune", 1, { timeout = false, quest = q })
        if not ok then return false, err end
        local turned, turnErr = Shared.turnIn(q, {
            choice = item, register_rewards = true })
        if not turned then
            return false, "quest 554 turn-in failed: " .. tostring(turnErr)
        end
        if not Shared.waitFor(item, owned(item) + 1, { timeout = 10000 })
            then
            return false, item .. " did not arrive after quest 554"
        end
    end
    return true
end

local function juggernautReward(item, quant)
    if have(item, quant) then return true end
    bot.drop.add(item)
    while owned(item) < quant do
        local steps = {
            { "Diamond of Nulgath", 13 },
            { "Dark Crystal Shard", 50 },
            { "Tainted Gem", 50 },
            { "Voucher of Nulgath (non-mem)", 1 },
            { "Gem of Nulgath", 20 },
        }
        for _, need in ipairs(steps) do
            local ok, err = Supplies.ensureMaterial(need[1], need[2], "Escherion")
            if not ok then return false, err end
        end
        local ok, err = Totem.farm(3, {})
        if not ok then return false, err end
        local q, acceptErr = Shared.acceptQuest(837)
        if not q then
            return false, "quest 837 did not accept: " .. tostring(acceptErr)
        end
        ok, err = Shared.huntMonster("underworld", "Undead Bruiser",
            "Undead Bruiser Rune", 1, { timeout = false, quest = q })
        if not ok then return false, err end
        local turned, turnErr = Shared.turnIn(q, {
            choice = item, register_rewards = true })
        if not turned then
            return false, "quest 837 turn-in failed: " .. tostring(turnErr)
        end
        if not Shared.waitFor(item, owned(item) + 1, { timeout = 10000 })
            then
            return false, item .. " did not arrive after quest 837"
        end
    end
    return true
end

local function farmWeaponReflection(item, quant)
    return farmQuest(5518, item, quant, {
        { map = "nostalgiaquest", monster = "Skeletal Viking",
            item = "Reflected Glory", qty = 5 },
        { map = "nostalgiaquest", monster = "Skeletal Warrior",
            item = "Divided Light", qty = 5 },
    })
end

local function frostbite(item, quant)
    if have(item, quant) then return true end
    if not memberRequired(item) then return false end
    local legion = bot.quest(793)
    if not legion.isCompleted() then
        print(LABEL .. ": Frostbite needs the Legion enlist chain"
            .. " (quest 793) finished first")
        return false
    end
    local ok, err = buyFarm(236, "blindingsnow")("Frosted Falchion", quant)
    if not ok then return false, err end
    local tokens = 70 * quant
    ok, err = LegionToken.main(tokens)
    if not ok then return false, "Legion Token: " .. tostring(err) end
    return buyFarm(238, "underworld")(item, quant)
end

local function painSaw(item, quant)
    if have(item, quant) then return true end
    if not bot.inventory.owns("Undead Champion") then
        print(LABEL .. ": PainSaw of Eidolon needs Undead Champion;"
            .. " complete the Legion intro first")
        return false
    end
    bot.drop.add({ item, "Judgement Scythe", "Soul Eater Advanced",
        "Legion Token", "Corrupted Dragon Slayer" })
    local function harvest()
        local q = bot.quest(824)
        local ok, err = Shared.huntItem("marsh2", {
            map = "marsh2", cell = "End", pad = "Left",
            monster = "Soulseeker", item = "Soul Scythe", qty = 1,
        }, { timeout = false, quest = q })
        if not ok then return false, err end
        ok, err = Shared.huntItem("marsh2", {
            map = "marsh2", monster = "Lesser Shadow Serpent",
            item = "Potent Viper's Blood", qty = 1,
        }, { timeout = false, quest = q })
        if not ok then return false, err end
        return Shared.huntItem("battleundera", {
            map = "battleundera", monster = "Skeletal Ice Mage",
            item = "Frostbit Skull", qty = 15,
        }, { timeout = false, quest = q })
    end
    local ok, err = Shared.cycleQuest(824, item, quant, nil, harvest,
        { maxStalls = 40 })
    if not ok then return false, err end
    return have(item, quant)
end

local function hanzamune(item, quant)
    if have(item, quant) then return true end
    bot.combat.rules("Kitsune", "rules.kitsune")
    bot.drop.add(item)
    local ok, err = Shared.huntInCell("kitsune", "Boss", "Left",
        "Kitsune", item, quant, { timeout = false })
    if not ok then return false, err end
    return true
end

local function mightySword(item, quant)
    return farmQuest(3343, item, quant, {
        { run = function() return Shared.updateChain(1416) end },
        { map = "wind", monster = "Cellot",
            item = "Cellot's Death Scale", qty = 1 },
        { map = "fire", monster = "Zellare",
            item = "Zellare's Death Scale", qty = 1 },
        { map = "water", monster = "Udaroth",
            item = "Udaroth's Death Scale", qty = 1 },
        { map = "dragonplane", monster = "Moganth",
            item = "Moganth's Death Scale", qty = 1 },
    }, { member = true, roll = true })
end

local function phoenixBlade(item, quant)
    if have(item, quant) then return true end
    if not memberRequired(item) then return false end
    local questId
    if bot.inventory.owns(5373) then
        questId = 2558
    elseif bot.inventory.owns(4809) then
        questId = 588
    else
        print(LABEL .. ": Phoenix Blade of Nulgath needs one of the"
            .. " Oblivion Blade of Nulgath pets (5373 or 4809)")
        return false
    end
    return farmQuest(questId, item, quant, {
        { run = function()
            if not have("Phoenix Blade", 1) then
                local ok, err = Shared.huntMonster("lair", "Onyx Lava Dragon",
                    "Phoenix Blade", 1, { timeout = false })
                if not ok then return false, err end
            end
            local ok, err = Supplies.ensureMaterial("Diamond of Nulgath", 10,
                "Escherion")
            if not ok then return false, err end
            ok, err = Supplies.ensureMaterial("Dark Crystal Shard", 5,
                "Escherion")
            if not ok then return false, err end
            ok, err = Supplies.ensureMaterial("Tainted Gem", 5, "Escherion")
            if not ok then return false, err end
            ok, err = Uni13.farmUni13(1)
            if not ok then return false, err end
            return Shared.huntMonster("underworld", "Undead Bruiser",
                "Undead Bruiser Sigil", 1, { timeout = false })
        end },
    })
end

local function soulreaper(item, quant)
    if have(item, quant) then return true end
    if not memberRequired(item) then return false end
    return farmQuest(571, item, quant, {
        { run = function()
            local ok, err = leeryContract("Godly Golden Dragon Axe", 1)
            if not ok then return false, err end
            ok, err = Supplies.ensureMaterial("Diamond of Nulgath", 10,
                "Escherion")
            if not ok then return false, err end
            ok, err = Supplies.ensureMaterial("Dark Crystal Shard", 5,
                "Escherion")
            if not ok then return false, err end
            ok, err = Supplies.ensureMaterial("Tainted Gem", 5, "Escherion")
            if not ok then return false, err end
            ok, err = Uni13.farmUni13(1)
            if not ok then return false, err end
            if not have("Abaddon's Terror", 1) then
                local hunted, huntErr = Shared.huntMonster("twilight",
                    "Abaddon", "Abaddon's Terror", 1, { timeout = false })
                if not hunted then return false, huntErr end
            end
            return true
        end },
    })
end

local function freshSouls(quant)
    local function ready()
        return bot.inventory.count("Fresh Soul") >= quant
            and bot.inventory.count("Unidentified 36") >= 1
    end
    if ready() then return true end
    local leveled = Leveling.farm(50)
    if not leveled then return false, "level 50 not reached" end
    bot.drop.add({ "Fresh Soul", "Unidentified 36" })
    while not ready() do
        local q, err = Shared.acceptQuest(7293)
        if not q then
            return false, "quest 7293 did not accept: " .. tostring(err)
        end
        local ok, huntErr = Shared.huntMonster("citadel",
            "Inquisitor Guard", "Fresh Soul?", 10,
            { timeout = false, quest = q })
        if not ok then return false, huntErr end
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest 7293 turn-in failed: " .. tostring(turnErr)
        end
    end
    return true
end

local function fourthDimensionGem()
    if have("4th Dimension Gem", 1) then return true end
    local ok, err = Shared.cycleQuest(5163, "4th Dimension Gem", 1, nil,
        function()
            return Shared.huntMonster("blackholesun", "Black Light Elemental",
                "Black Light", 5, { timeout = false })
        end)
    if not ok then return false, err end
    return true
end

local function ensureUni25()
    if have("Unidentified 25", 1) then return true end
    local gold = tonumber(engine.player.gold) or 0
    if gold < 15000000 then
        if not GoldFarm.farm(15000000) then
            return false, "gold did not reach 15000000"
        end
    end
    local ok, err = Shared.buyAndWait(1951, "tercessuinotlim",
        "Unmoulded Fiend Essence")
    if not ok then return false, "Unmoulded Fiend Essence buy failed: "
        .. tostring(err) end
    ok, err = Shared.buyAndWait(1951, "tercessuinotlim", "Unidentified 25")
    if not ok then return false, "Unidentified 25 buy failed: "
        .. tostring(err) end
    return have("Unidentified 25", 1)
end

local function hollowbornOblivionBlade(item, quant)
    if have(item, quant) then return true end
    local leveled = Leveling.farm(80)
    if not leveled then return false, "level 80 not reached" end
    local ok, err = Supplies.ensureMaterial("Voucher of Nulgath (non-mem)",
        1, "Escherion")
    if not ok then return false, err end
    bot.drop.add(item)
    local function harvest()
        local ok2, err2 = ArchfiendOrbs.getArchfiendEnchantedOrbs()
        if not ok2 then return false, err2 end
        ok2, err2 = Uni13.farmUni13(1)
        if not ok2 then return false, err2 end
        ok2, err2 = Supplies.ensureMaterial("Diamond of Nulgath", 500,
            "Escherion")
        if not ok2 then return false, err2 end
        ok2, err2 = ensureUni25()
        if not ok2 then return false, err2 end
        ok2, err2 = ArchfiendsFavor.farm(1000)
        if not ok2 then return false, err2 end
        ok2, err2 = Supplies.ensureMaterial("Blood Gem of the Archfiend",
            50, "Escherion")
        if not ok2 then return false, err2 end
        ok2, err2 = Shared.huntMonster("lostruinswar", "Diabolical Warlord",
            "Diabolical Minion's Seed", 1, { timeout = false })
        if not ok2 then return false, err2 end
        ok2, err2 = fourthDimensionGem()
        if not ok2 then return false, err2 end
        ok2, err2 = Shared.huntMonster("goldenarena", "Blessed Dragon",
            "Celestial Seal", 1, { timeout = false })
        if not ok2 then return false, err2 end
        ok2, err2 = Shared.huntMonster("shadowattack", "Death",
            "Death's Power", 1, { timeout = false })
        if not ok2 then return false, err2 end
        return freshSouls(350)
    end
    ok, err = Shared.cycleQuest(7294, item, quant, nil, harvest)
    if not ok then return false, err end
    return have(item, quant)
end

local function superFanRock(item, quant)
    if have(item, quant) then return true end
    local ok, err = SwagToken.farm("A", 2 * quant)
    if not ok then return false, err end
    return buyFarm(325, "collection")(item, quant)
end

local function spiritHunter(item, quant)
    if have(item, quant) then return true end
    if not memberRequired(item) then return false end
    local function questReward(questId, reward, target, map, monster,
        dropId, dropQty)
        if have(reward, target) then return true end
        local ok, err = Shared.cycleQuest(questId, reward, target, nil,
            function()
                return Shared.huntMonster(map, monster, dropId, dropQty,
                    { timeout = false })
            end)
        if not ok then return false, err end
        return true
    end
    local ok, err = questReward(1694, "Screamwave", 18 * quant,
        "bludrut3", "Siren", 11182, 5)
    if not ok then return false, err end
    ok, err = questReward(1695, "Spirit Ward Sigil", 2 * quant,
        "bludrut4", "Groglurk", 11185, 1)
    if not ok then return false, err end
    ok, err = questReward(1693, "Ectoamber", 5 * quant,
        "bludrut", "Rattlebones", 11180, 10)
    if not ok then return false, err end
    ok, err = Shared.buyAndWait(375, "bludrut", "SpiritHunter Blades", quant)
    if not ok then return false, err end
    ok, err = Shared.buyAndWait(375, "bludrut", item, quant)
    if not ok then return false, err end
    return have(item, quant)
end

local function boneSword(item, quant)
    if have(item, quant) then return true end
    bot.drop.add({ item, "Small Skull" })
    while owned(item) < quant do
        local q7, err = Shared.acceptQuest(7)
        if not q7 then
            return false, "quest 7 did not accept: " .. tostring(err)
        end
        while owned("Small Skull") < 8 do
            local q5, acceptErr = Shared.acceptQuest(5)
            if not q5 then
                return false, "quest 5 did not accept: " .. tostring(acceptErr)
            end
            local ok, huntErr = Shared.huntMonster("graveyard",
                "Big Jack Sprat", "Jack Sprat's Funny Bone", 1,
                { timeout = false, quest = q5 })
            if not ok then return false, huntErr end
            local turned, turnErr = Shared.turnIn(q5,
                { register_rewards = true })
            if not turned then
                return false, "quest 5 turn-in failed: " .. tostring(turnErr)
            end
        end
        local turned, turnErr = Shared.turnIn(q7,
            { register_rewards = true })
        if not turned then
            return false, "quest 7 turn-in failed: " .. tostring(turnErr)
        end
        if not Shared.waitFor(item, owned(item) + 1, { timeout = 10000 })
            then
            return false, item .. " did not arrive after quest 7"
        end
    end
    return true
end

local function burnItDown(item, quant)
    if have(item, quant) then return true end
    local q = bot.quest(187)
    local known, why = q.ensureKnown()
    if not known then return false, "quest 187 did not load: " .. tostring(why) end
    if q.isDailyComplete() then
        print(LABEL .. ": daily quest 187 (Fire Gem) is already done today")
        return false
    end
    bot.drop.add(item)
    local accepted, err = Shared.acceptQuest(187)
    if not accepted then
        return false, "quest 187 did not accept: " .. tostring(err)
    end
    local ok, huntErr = Shared.huntInCell("portalundead", "Enter", "Spawn",
        nil, "Fire Gem", 1, { timeout = false, quest = accepted })
    if not ok then return false, huntErr end
    local turned, turnErr = Shared.turnIn(accepted, { register_rewards = true })
    if not turned then
        return false, "quest 187 turn-in failed: " .. tostring(turnErr)
    end
    if not Shared.waitFor(item, owned(item) + 1, { timeout = 10000 }) then
        return false, item .. " did not arrive after quest 187"
    end
    return owned(item) >= quant
end

local function alteonsPride(item, quant)
    if have(item, quant) then return true end
    local faction = bot.faction("Good")
    if not faction or faction.rank < 7 then
        local ok, err = GoodRep.main(7)
        if ok == false then
            return false, "Good rep: " .. tostring(err)
        end
    end
    return buyFarm(88, "castle")(item, quant)
end

local function balrogBlade(item, quant)
    if have(item, quant) then return true end
    if not achievement("ia0", 5) then
        print(LABEL .. ": you do not have access to the Beta Shop"
            .. " for Balrog Blade")
        return false
    end
    return menuBuy(5)(item, quant)
end

local function overlordsDoomBlade(item, quant)
    if have(item, quant) then return true end
    if not achievement("ip0", 27) then
        print(LABEL .. ": you do not have access to the Toy Sepulchure Shop"
            .. " for Overlord's DoomBlade")
        return false
    end
    return menuBuy(340)(item, quant)
end

local function undeadPlagueSpear(item, quant)
    if have(item, quant) then return true end
    if achievement("ia0", 5) then
        return menuBuy(5)(item, quant)
    end
    return huntFarm("graveyard", "Big Jack Sprat")(item, quant)
end

local function unarmed(item, quant)
    if have(item, quant) then return true end
    if not memberRequired(item) then return false end
    return menuBuy(1536)(item, quant)
end

local merge = require("lib.merge")

local M = merge.create({
    label = LABEL,
    shop = SHOP,
    map = MAP,
    defaultItem = "Dual Default Sword",
    prerequisites = prerequisites,
    ingredients = {
        -- Every merge costs one of these.
        ["Weapon Reflection"] = { kind = "farm", farm = farmWeaponReflection },

        -- Farmed directly.
        ["Abaddon's Terror"] = { kind = "farm",
            farm = memberHuntFarm("twilight", "Abaddon") },
        ["Alteon's Pride"] = { kind = "farm", farm = alteonsPride },
        ["Axe of the Black Knight"] = { kind = "hunt", map = "greenguardwest",
            cell = "BKWest15", pad = "Down", monster = "Black Knight" },
        ["Balor's Cruelty"] = { kind = "farm",
            farm = memberHuntFarm("twilight", "Abaddon") },
        ["Balrog Blade"] = { kind = "farm", farm = balrogBlade },
        ["Bane of Nulgath"] = { kind = "farm", farm = function(item, quant)
            return have(item, quant) or Larvae.farm("Bane of Nulgath", quant)
        end },
        ["Big 100K"] = { kind = "buy", shopId = 3, map = "swordhaven" },
        ["Blade of Affliction"] = { kind = "buy", shopId = 68,
            map = "tercessuinotlim" },
        ["Blade of Awe"] = { kind = "farm",
            farm = moduleFarm(BladeOfAwe, "main") },
        ["Blessed Coffee Cup"] = { kind = "quest", quest = 5405,
            registerDrops = "all", needs = {
                { map = "sandsea", monster = "Oasis Monkey",
                    item = "Pally Luwak Beans", qty = 1 },
            } },
        ["Blinding Light of Destiny (Axe)"] = { item = "Blinding Light of Destiny",
            kind = "farm", farm = moduleFarm(BlindingLight, "getBLoD") },
        ["Blinding Light of Destiny"] = { kind = "farm",
            farm = moduleFarm(BlindingLight, "getBLoD") },
        ["Blister's Chainsaw 08"] = { kind = "farm", farm = rareIngredient },
        ["Blood Axe Of Destruction (1)"] = { item = "Blood Axe Of Destruction",
            kind = "hunt", map = "infernalspire", cell = "r2", pad = "Left" },
        ["Blood Axe Of Destruction"] = { kind = "hunt", map = "infernalspire",
            cell = "r2", pad = "Left" },
        ["Bloodriver"] = { kind = "farm", farm = rareIngredient },
        ["Bone Sword"] = { kind = "farm", farm = boneSword },
        ["Boom Went The Dynamite"] = { kind = "farm",
            farm = memberHuntFarm("banished", "Desterrat Moya") },
        ["Burn it Down"] = { kind = "farm", farm = burnItDown },
        ["Burning Blade Of Abezeth"] = { kind = "farm",
            farm = moduleFarm(BurningBlade, "getBBoA") },
        ["Ceremonial Legion Blade"] = { kind = "farm",
            farm = rareIngredient },
        ["Corpse Maker of Nulgath"] = { kind = "farm", farm = function(item, quant)
            if have(item, quant) then return true end
            return Dirtlickers.farmIngredient(item, quant)
        end },
        ["Cruel Axe of Midnight"] = { kind = "hunt", map = "greenguardwest",
            cell = "BKWest15", pad = "Down", monster = "Black Knight" },
        ["Crusader Sword"] = { kind = "hunt", map = "citadel",
            monster = "Crusader" },
        ["Crystal Claymore"] = { kind = "buy", shopId = 48, map = "castle" },
        ["Cysero's Potato"] = { kind = "quest", quest = 5528,
            registerDrops = "all", needs = {
                { map = "nostalgiaquest", monster = "Zardman Grunt",
                    item = "Enchanted Rubber Ducky", qty = 1 },
            } },
        ["Crystal Phoenix Blade of Nulgath"] = { kind = "farm",
            farm = function(item, quant)
                if have(item, quant) then return true end
                return NulgathDiamond.farmIngredient(item, quant)
            end },
        ["Dark Crystal Claymore"] = { kind = "buy", shopId = 47,
            map = "shadowfall" },
        ["Ddog Sea Serpent Sword"] = { kind = "farm", farm = function(item, quant)
            if not have(item, quant) and not memberRequired(item) then
                return false
            end
            return leeryContract(item, quant)
        end },
        ["Default Sword"] = { kind = "buy", shopId = 16, map = "yulgar" },
        ["Dragon Saw"] = { kind = "buy", shopId = 16, map = "yulgar" },
        ["DragonBlade of Nulgath"] = { kind = "farm",
            farm = moduleFarm(DragonBlade, "getDragonBlade", true) },
        ["Eternity Blade"] = { kind = "quest", quest = 3485,
            registerDrops = "all", needs = {
                { map = "towerofdoom10", monster = "Slugbutter",
                    item = "Eternity Blade", qty = 1 },
            } },
        ["Excavated Glaive: Sword"] = { kind = "buy", shopId = 753,
            map = "artistalley" },
        ["Fiendish Blood Blade"] = { kind = "hunt", map = "bludrut4",
            monster = "Groglurk" },
        ["Frostbite (Sword)"] = { item = "Frostbite", kind = "farm",
            farm = frostbite },
        ["Frostbite"] = { kind = "farm", farm = frostbite },
        ["Godly Mace of the Ancients"] = { kind = "farm",
            farm = memberBuy(44, "citadel") },
        ["Golden Blade of Fate (Sword)"] = { item = "Golden Blade of Fate",
            kind = "farm", farm = moduleFarm(GoldenBlade, "main") },
        ["Golden Blade of Fate"] = { kind = "farm",
            farm = moduleFarm(GoldenBlade, "main") },
        ["Golden Phoenix Sword"] = { kind = "farm",
            farm = rareIngredient },
        ["Grumpy Warhammer"] = { kind = "hunt", map = "boxes",
            monster = "Sneeviltron" },
        ["Guardian of Virtue"] = { kind = "farm",
            farm = rareIngredient },
        ["Hanzamune Dragon Koi Blade"] = { kind = "farm",
            farm = hanzamune },
        ["Hex Blade of Nulgath"] = { kind = "farm", farm = function(item, quant)
            return have(item, quant)
                or Larvae.farm("Hex Blade of Nulgath", quant)
        end },
        ["Hollowborn Oblivion Blade"] = { kind = "farm",
            farm = hollowbornOblivionBlade },
        ["Honor Guard's Blade"] = { kind = "farm",
            farm = rareIngredient },
        ["Hydra Blade"] = { kind = "buy", shopId = 4, map = "swordhaven" },
        ["Iron Dreadsaw"] = { kind = "merge", shop = Dirtlickers },
        ["Iron Spear"] = { kind = "buy", shopId = 16, map = "yulgar" },
        ["Katana of Revontheus"] = { kind = "farm",
            farm = rareIngredient },
        ["KneeCapper"] = { kind = "farm", farm = rareIngredient },
        ["Krom's Brutality"] = { kind = "hunt", map = "forest",
            monster = "Boss Zardman" },
        ["Kuro's Wrath"] = { kind = "hunt", map = "river",
            monster = "Kuro" },
        ["Legendary Magma Sword"] = { kind = "farm",
            farm = rareIngredient },
        ["Leviasea Sword"] = { kind = "farm",
            farm = memberBuy(69, "yulgar") },
        ["Light Prismatic Katana"] = { kind = "buy", shopId = 131,
            map = "akiba" },
        ["Lilith Katana"] = { kind = "hunt", map = "elemental",
            monster = "Mana Golem" },
        ["Loyalty Blade of the Nation"] = { kind = "merge",
            shop = NulgathDiamond },
        ["Mace of the Grand Inquisitor"] = { kind = "hunt",
            map = "citadel", monster = "Grand Inquisitor" },
        ["Mammoth Crusher Blade"] = { kind = "hunt", map = "lair",
            monster = "Bronze Draconian" },
        ["Maximillian's Whip"] = { kind = "farm",
            farm = rareIngredient },
        ["Mighty Sword of the Dragons"] = { item = "Mighty Sword Of The Dragons",
            kind = "farm", farm = mightySword },
        ["Mighty Sword Of The Dragons"] = { kind = "farm", farm = mightySword },
        ["Morning Star"] = { kind = "hunt", map = "forest",
            monster = "Boss Zardman" },
        ["Necrotic Sword of Doom (Sword)"] = { item = "Necrotic Sword of Doom",
            kind = "farm", farm = moduleFarm(NecroticSword, "getNSOD") },
        ["Necrotic Sword of Doom"] = { kind = "farm",
            farm = moduleFarm(NecroticSword, "getNSOD") },
        ["Oblivion of Nulgath"] = { kind = "farm", farm = juggernautReward },
        ["Overfiend Blade of Nulgath"] = { kind = "farm",
            farm = function(item, quant)
                if have(item, quant) then return true end
                return Dirtlickers.farmIngredient(item, quant)
            end },
        ["Overlord's DoomBlade"] = { kind = "farm", farm = overlordsDoomBlade },
        ["PainSaw of Eidolon"] = { kind = "farm", farm = painSaw },
        ["Party Slasher Birthday Sword"] = { kind = "farm",
            farm = rareIngredient },
        ["Mystic Pencil of Endless Scribbles"] = { kind = "farm",
            farm = rareIngredient },
        ["Phoenix Blade of Nulgath"] = { kind = "farm",
            farm = phoenixBlade },
        ["Platinum Axe of Destiny"] = { kind = "farm",
            farm = rareIngredient },
        ["Rapier of Skulls"] = { kind = "farm",
            farm = rareIngredient },
        ["ReignBringer"] = { kind = "buy", shopId = 4, map = "swordhaven" },
        ["Risoluto"] = { kind = "hunt", map = "necrocavern",
            monster = "Chaos Vordred" },
        ["A Rock"] = { kind = "farm", farm = superFanRock },
        ["Shadow Spear of Nulgath"] = { kind = "farm",
            farm = rareIngredient },
        ["Shadow Terror Axe"] = { kind = "hunt", map = "battleundera",
            monster = "Bone Terror" },
        ["ShadowReaper Of Doom"] = { kind = "farm",
            farm = moduleFarm(ShadowReaper, "getShadowReaperOfDoom") },
        ["Shadowworn"] = { kind = "hunt", map = "shadowrealmpast",
            monster = "Shadow Lord" },
        ["Soul Terror Sword"] = { kind = "hunt", map = "battleundera",
            monster = "Bone Terror" },
        ["Soulreaper of Nulgath"] = { kind = "farm", farm = soulreaper },
        ["Star Sword"] = { kind = "farm", farm = rareIngredient },
        ["Star Sword Breaker"] = { kind = "farm",
            farm = rareIngredient },
        ["TheWicked"] = { kind = "farm", farm = rareIngredient },
        ["Ugly Stick"] = { kind = "buy", shopId = 39, map = "newbie" },
        ["Unarmed"] = { kind = "farm", farm = unarmed },
        ["Undead Plague Spear"] = { kind = "farm",
            farm = undeadPlagueSpear },
        ["WarpForce War Shovel 20K"] = { kind = "farm",
            farm = rareIngredient },
        ["Phoenix Blade"] = { kind = "hunt", map = "lair",
            monster = "Red Dragon" },
        ["SpiritHunter Katana"] = { kind = "farm", farm = spiritHunter },
    },
})

if IS_MAIN then
    M.main()
end

return M
