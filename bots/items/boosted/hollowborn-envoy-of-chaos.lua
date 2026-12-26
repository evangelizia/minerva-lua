--- name: Hollowborn Envoy of Chaos
--- keywords: hollowborn envoy of chaos, hollowborn chaos envoy, envoy of chaos, chaos envoy, hollowdeep, stirring discord, in the beasts shadow, unique quarry, wavering illusions, shadows of disdain, persisting mayhem, drakath armor, lae
--- select[Stirring Discord reward]: None, All, Hollowborn Chaos Warrior, Hollowborn Chaos Morph, Hollowborn Chaotic Wings
--- select[In The Beasts Shadow reward]: None, All, Hollowborn Omega Blades, Hollowborn Omega Sword, Hollowborn Chaos Unlocker
--- select[Unique Quarry reward]: None, All, Hollowborn Benevolent Locks, Hollowborn Malignant Locks, Hollowborn Face of Chaos, Hollowborn Gaze of Chaos
--- select[Wavering Illusions reward]: None, All, Hollowborn Eye of Chaos, Hollowborn Wings of Chaos, Hollowborn Chaotic Portal
--- select[Shadows Of Disdain reward]: None, All, Hollowborn Envoy of Chaos, Hollowborn Alignment Aspects, Hollowborn Blade of Chaos Cape, Hollowborn Chaotic Portal, Hollowborn Blade of Chaos, Hollowborn Claw of Chaos
--- select[Persisting Mayhem reward]: None, All, Hollowborn Benevolent, Hollowborn Benevolent Morph, Hollowborn Malignant, Hollowborn Malignant Morph, Idle Hollowborn Envoy of Chaos, Hollowborn Blade of Chaos (Floor), Hollowborn Blades of Chaos, Hollowborn Omega Swords, Hollowborn Chaos Unlockers
--- select[Get all rewards]: Yes, No
--- select[Bank rewards]: Yes, No

-- Hollowborn Envoy of Chaos, ported from
-- Hollowborn/HollowbornChaosEnvoy (CoreHollowbornChaosEnvoy.GetAll):
-- Lae's six Hollowdeep quests (8998-9003, chain slot values in
-- order). Each quest is a choice-reward farm: All turns in until
-- every choice reward is owned (bank, house and equipped copies
-- count), a named reward turns in until that item is owned, and
-- nil completes the quest once, which is how the chain unlocks
-- for the next quest. Shadows Of Disdain always pays the Envoy
-- armor itself; its choice list is the other five pieces.
-- Requirements cross-checked on the wiki's Lae's Quests page
-- (Hollowdeep section) and the item pages.
--
-- Reused instead of reimplemented: Lae's Hardcore Contract
-- (bots/items/boosted/radiant-goddess-of-war), leveling
-- (bots/farm/leveling), Chaos Militia rank 5 for the Chaotic
-- Knight Helm (bots/rep/chaos-militia), Relic of Chaos
-- (bots/farm/materials/relic-of-chaos), the Queen's Secrets
-- chapter and the rest of Queen of Monsters for the Chaos
-- PuppetMaster badge (bots/story/queen-of-monsters), the
-- Eternal Drakath set and Original Drakath Armor
-- (bots/items/boosted/eternal-drakath-set), gold
-- (bots/farm/gold-farm) and gold vouchers (lib.gold-voucher).
-- Ascended Face of Chaos is the small AscendedDrakathGear hunt
-- over quest 3767 inlined below; Fragments of the Lords A/B are
-- the Chaos Avenger armor hunts over shop 2055 inlined below;
-- Titan Drakath is the four-piece Titan Strike chain inlined
-- below over the Titan Attack story (bots/story/titan-attack),
-- not the full Titan Strike merge shop.
--
-- Not ported, matching the other ports: Skua's Solo/Farm class
-- swaps (fights use the equipped class, so bring a solo-capable
-- one for the Chaos Lords, Champion of Chaos, Titan Drakath and
-- the other bosses) and its publicRoom pins (travel joins the
-- configured room). Boss rules are published for Escherion,
-- Kitsune and Ledgermayne.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "HollowbornEnvoy"

local Shared = require("lib.shared")
local Radiant = require("bots.items.boosted.radiant-goddess-of-war")
local EternalDrakath = require("bots.items.boosted.eternal-drakath-set")
local Leveling = require("bots.farm.leveling")
local ChaosMilitia = require("bots.rep.chaos-militia")
local Relic = require("bots.farm.materials.relic-of-chaos")
local GoldFarm = require("bots.farm.gold-farm")
local Voucher = require("lib.gold-voucher")
local TitanAttack = require("bots.story.titan-attack")
local QueensSecrets = require("bots.story.queen-of-monsters.09-the-queens-secrets")

local CONTRACT = "Lae's Hardcore Contract"
local HELM = "Chaotic Knight Helm"
local FACE_OF_CHAOS = "Ascended Face of Chaos"
local SUPREME_STAFF = "Supreme Arcane Staff of Chaos"
local SUPREME_STAFF_BASE = "The Supreme Arcane Staff"
local PUPPETMASTER = "Chaos PuppetMaster"
local TITAN_DRAKATH = "Titan Drakath"
local CHAOROOT = "Chaoroot"

local QOM_CHAPTERS = {
    "bots.story.queen-of-monsters.01-the-theft-of-light",
    "bots.story.queen-of-monsters.02-doomwood-paladins-trial",
    "bots.story.queen-of-monsters.03-darkovia-dark-diaspora",
    "bots.story.queen-of-monsters.04-shadowfall-darkness-rising",
    "bots.story.queen-of-monsters.05-swordhaven-the-new-world",
    "bots.story.queen-of-monsters.06-the-destroyer",
    "bots.story.queen-of-monsters.07-the-reshaper",
    "bots.story.queen-of-monsters.08-the-book",
    "bots.story.queen-of-monsters.09-the-queens-secrets",
    "bots.story.queen-of-monsters.10-brightoak",
    "bots.story.queen-of-monsters.11-celestial-arena",
    "bots.story.queen-of-monsters.12-infernal-arena",
    "bots.story.queen-of-monsters.13-living-dungeon",
    "bots.story.queen-of-monsters.14-celestial-past",
    "bots.story.queen-of-monsters.15-infernal-paradise",
    "bots.story.queen-of-monsters.16-infernal-dianoia",
}

local REWARDS = {
    [8998] = {
        "Hollowborn Chaos Warrior", "Hollowborn Chaos Morph",
        "Hollowborn Chaotic Wings",
    },
    [8999] = {
        "Hollowborn Omega Blades", "Hollowborn Omega Sword",
        "Hollowborn Chaos Unlocker",
    },
    [9000] = {
        "Hollowborn Benevolent Locks", "Hollowborn Malignant Locks",
        "Hollowborn Face of Chaos", "Hollowborn Gaze of Chaos",
    },
    [9001] = {
        "Hollowborn Eye of Chaos", "Hollowborn Wings of Chaos",
        "Hollowborn Chaotic Portal",
    },
    [9002] = {
        "Hollowborn Alignment Aspects", "Hollowborn Blade of Chaos Cape",
        "Hollowborn Chaotic Portal", "Hollowborn Blade of Chaos",
        "Hollowborn Claw of Chaos",
    },
    [9003] = {
        "Hollowborn Benevolent", "Hollowborn Benevolent Morph",
        "Hollowborn Malignant", "Hollowborn Malignant Morph",
        "Idle Hollowborn Envoy of Chaos", "Hollowborn Blade of Chaos (Floor)",
        "Hollowborn Blades of Chaos", "Hollowborn Omega Swords",
        "Hollowborn Chaos Unlockers",
    },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function chainDone(id)
    return Shared.chainCompleted(bot.quest(id))
end

local function say(text)
    print(LABEL .. ": " .. text)
end

local function sagaCall(fn, label)
    local called, result, err = pcall(fn)
    if not called then
        return false, label .. " failed: " .. tostring(result)
    end
    if result == false then
        return false, label .. " did not complete"
            .. (err and (": " .. tostring(err)) or "")
    end
    return true
end

local function experience(level)
    if (bot.player.level or 0) >= level then return true end
    say("farming experience to level " .. level)
    local ok, err = Leveling.main(level)
    if not ok then return false, err end
    return true
end

-- Buy a shop row whose turn-ins include Gold Vouchers: buy the
-- vouchers with held gold first (the row's own turn-in list says
-- how many), then buy through the shared merge buyer.
local function buyWithVouchers(shopId, map, item)
    Shared.withdrawBank(item)
    if bot.inventory.count(item) >= 1 then return true end
    local shop = bot.shop(shopId, map)
    local opened, row = pcall(function()
        shop:open()
        return shop:row(item)
    end)
    if opened and row and row.turnin then
        for _, need in ipairs(row.turnin) do
            local needName = engine.inventory.nameOf(need.item_id)
            local size = needName and needName:match("^Gold Voucher (.+)$")
            if size then
                local ok, err = Voucher.buy(size, need.qty or 1)
                if not ok then return false, item .. ": " .. tostring(err) end
                local bagged, bagErr = Shared.ensureBag(needName, need.qty or 1)
                if not bagged then return false, bagErr end
            end
        end
    end
    return Shared.buyAndWait(shopId, map, item, 1)
end

local function runStep(step, q)
    if step.run then
        return step.run(q)
    elseif step.buy then
        return buyWithVouchers(step.buy.shop, step.buy.map, step.buy.item)
    elseif step.cell then
        return Shared.huntInCell(step.map, step.cell, step.pad or "Left",
            step.monster, step.item, step.qty or 1,
            { timeout = false, quest = q })
    end
    return Shared.huntMonster(step.map, step.monster, step.item,
        step.qty or 1, { timeout = false, quest = q })
end

local function countOwned(rewards)
    local owned = 0
    for _, name in ipairs(rewards) do
        if bot.inventory.owns(name) then owned = owned + 1 end
    end
    return owned
end

-- One Envoy quest farm. reward is nil (complete once), "All", or a
-- reward item name. A named reward that is always granted instead
-- of chosen (the Envoy armor itself) turns in with the default
-- choice and completes on ownership.
local function farmQuest(id, label, steps, reward)
    local rewards = REWARDS[id]
    bot.drop.add(rewards)
    for _, step in ipairs(steps) do
        if step.item then bot.drop.add(step.item) end
    end
    local stalls, lastOwned = 0, -1
    while true do
        local done
        if reward == "All" then
            done = countOwned(rewards) >= #rewards and chainDone(id)
        elseif reward then
            done = bot.inventory.owns(reward) and chainDone(id)
        else
            done = chainDone(id)
        end
        if done then return true end

        local q, acceptErr = Shared.acceptQuest(id, { skip_once = true })
        if not q then
            if acceptErr then
                return false, label .. ": quest " .. id
                    .. " did not accept: " .. tostring(acceptErr)
            end
            return true
        end
        for _, step in ipairs(steps) do
            local ok, err = runStep(step, q)
            if not ok then
                return false, label .. ": " .. tostring(err)
            end
        end

        local choice = nil
        if reward == "All" then
            for _, name in ipairs(rewards) do
                if not bot.inventory.owns(name) then choice = name break end
            end
        elseif reward then
            for _, name in ipairs(rewards) do
                if name == reward then choice = reward break end
            end
        end
        local turned, turnErr = Shared.turnIn(q, {
            choice = choice, register_rewards = true })
        if not turned then
            return false, label .. ": quest " .. id .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if reward == nil then return true end

        local owned = countOwned(rewards)
        if owned <= lastOwned then
            stalls = stalls + 1
            if stalls >= 3 then
                return false, label .. ": no new reward after turn-in (holding "
                    .. owned .. "/" .. #rewards .. ")"
            end
        else
            stalls = 0
            lastOwned = owned
        end
        say(label .. " " .. owned .. "/" .. #rewards)
    end
end

local function ensurePrevious(prevId, completeOnceFn)
    if chainDone(prevId) then return true end
    return completeOnceFn(nil)
end

local function ensureContract()
    local ok, err = Radiant.ensureHardcoreContract()
    if not ok then return false, err end
    local bagged, bagErr = Radiant.ensureBagItem(CONTRACT, 1)
    if not bagged then return false, CONTRACT .. ": " .. tostring(bagErr) end
    return true
end

local function ensureFaceOfChaos()
    if bot.inventory.owns(FACE_OF_CHAOS) then return true end
    local ok, err = EternalDrakath.getOriginalDrakathArmor()
    if not ok then return false, "Original Drakath Armor: " .. tostring(err) end
    local q, acceptErr = Shared.acceptQuest(3767)
    if not q then
        return false, "quest 3767 did not accept: " .. tostring(acceptErr)
    end
    bot.drop.add(FACE_OF_CHAOS)
    say("hunting Ascended Face of Chaos in towerofdoom4 (quest 3767)")
    local hunted, huntErr = Shared.huntMonster("towerofdoom4",
        "Dread Stranglerfish", FACE_OF_CHAOS, 1,
        { timeout = false, quest = q })
    if not hunted then return false, huntErr end
    if not bot.inventory.owns(FACE_OF_CHAOS) then
        return false, FACE_OF_CHAOS .. " did not drop off Dread Stranglerfish"
    end
    return true
end

local function ensureChaoroot()
    if bot.inventory.count(CHAOROOT) >= 30 then return true end
    if (tonumber(bot.player.gold) or 0) < 900000 then
        if not GoldFarm.farm(900000) then
            return false, "gold did not reach 900000 for Chaoroot receipts"
        end
    end
    local bought, buyErr = Shared.buyAndWait(1951, "tercessuinotlim",
        "Receipt of Swindle", 3)
    if not bought then return false, "Receipt of Swindle buy failed: "
        .. tostring(buyErr) end
    local missing = 30 - bot.inventory.count(CHAOROOT)
    bought, buyErr = Shared.buyAndWait(1951, "tercessuinotlim", CHAOROOT, missing)
    if not bought then return false, "Chaoroot buy failed: " .. tostring(buyErr) end
    return Shared.ensureBag(CHAOROOT, 30)
end

local function ensureSupremeStaff()
    if bot.inventory.owns(SUPREME_STAFF) then return true end
    if not bot.inventory.owns(SUPREME_STAFF_BASE) then
        pcall(require, "rules.ledgermayne")
        bot.combat.rules("Ledgermayne", "rules.ledgermayne")
        bot.drop.add(SUPREME_STAFF_BASE)
        say("hunting The Supreme Arcane Staff off Ledgermayne")
        local hunted, huntErr = Shared.huntMonster("ledgermayne",
            "Ledgermayne", SUPREME_STAFF_BASE, 1, { timeout = false })
        if not hunted then return false, huntErr end
    end
    local bought, buyErr = buyWithVouchers(1999, "deepforest", SUPREME_STAFF)
    if not bought then return false, buyErr end
    if not bot.inventory.owns(SUPREME_STAFF) then
        return false, SUPREME_STAFF .. " did not arrive after buying it"
    end
    return true
end

local function runQueenOfMonsters()
    for _, path in ipairs(QOM_CHAPTERS) do
        local loaded, module = pcall(require, path)
        if not loaded then
            return false, path .. " did not load: " .. tostring(module)
        end
        local ok, err = sagaCall(function() return module.main() end, path)
        if not ok then return false, err end
    end
    return true
end

local function ensurePuppetMaster()
    if bot.inventory.owns(PUPPETMASTER) then
        return Shared.ensureBag(PUPPETMASTER, 1)
    end
    local bought = Shared.buyAndWait(2004, "downbelow", PUPPETMASTER, 1,
        { coins = true })
    if bought and bot.inventory.owns(PUPPETMASTER) then
        return Shared.ensureBag(PUPPETMASTER, 1)
    end
    say("Chaos PuppetMaster buy refused; the shop needs the Chaos "
        .. "PuppetMaster badge, running Queen of Monsters first")
    local ok, err = runQueenOfMonsters()
    if not ok then return false, err end
    bought, err = Shared.buyAndWait(2004, "downbelow", PUPPETMASTER, 1,
        { coins = true })
    if not bought then return false, err end
    if not bot.inventory.owns(PUPPETMASTER) then
        return false, PUPPETMASTER .. " did not arrive after the "
            .. "Queen of Monsters story"
    end
    return Shared.ensureBag(PUPPETMASTER, 1)
end

-- Titan Drakath (armor), Skua's TitanStrikeGearMerge pieces for
-- this one armor: Titan Paladin and Vindicator Titan XL from the
-- Titan Attack shop (2149), Titanic Destroyer and Heroic Titan
-- from Titan Strike (2154), then the armor itself. Ingredient
-- hunts are the merge script's, voucher turn-ins come off the
-- shop rows at runtime.
local function huntToBag(map, monster, item, qty, cell, pad)
    if bot.inventory.count(item) >= qty then return true end
    local ok, err
    if cell then
        ok, err = Shared.huntInCell(map, cell, pad or "Left", monster, item,
            qty, { timeout = false })
    else
        ok, err = Shared.huntMonster(map, monster, item, qty,
            { timeout = false })
    end
    if not ok then return false, item .. " hunt failed: " .. tostring(err) end
    return bot.inventory.count(item) >= qty
end

local function ensureTitanPiece(item, shop, map, hunts)
    if bot.inventory.owns(item) then return true end
    bot.drop.add(item)
    for _, hunt in ipairs(hunts) do
        local ok, err = huntToBag(hunt.map, hunt.monster, hunt.item,
            hunt.qty, hunt.cell, hunt.pad)
        if not ok then return false, err end
    end
    local bought, buyErr = buyWithVouchers(shop, map, item)
    if not bought then return false, buyErr end
    if not bot.inventory.owns(item) then
        return false, item .. " did not arrive after buying it"
    end
    return true
end

local function ensureTitanDrakath()
    if bot.inventory.owns(TITAN_DRAKATH) then return true end
    if not completedBefore(8777) then
        local ok, err = sagaCall(function() return TitanAttack.main() end,
            "Titan Attack story")
        if not ok then return false, err end
    end
    say("farming Titan Drakath pieces")
    local ok, err = ensureTitanPiece("Titan Paladin", 2149, "titanattack", {
        { map = "titanattack", monster = "Chaorrupted Bandit",
            item = "AntiTitan Supplies", qty = 100 },
        { map = "titanattack", monster = "Titanic Vindicator",
            item = "Titanic Fluid", qty = 40 },
    })
    if not ok then return false, err end
    ok, err = ensureTitanPiece("Vindicator Titan XL", 2149, "titanattack", {
        { map = "titanattack", monster = "Chaorrupted Bandit",
            item = "AntiTitan Supplies", qty = 100 },
        { map = "titanattack", monster = "Titanic Vindicator",
            item = "Titanic Fluid", qty = 40 },
        { map = "titanattack", monster = "Titanic Vindicator",
            item = "Vindicator Titan", qty = 1 },
    })
    if not ok then return false, err end
    ok, err = ensureTitanPiece("Titanic Destroyer", 2154, "titanstrike", {
        { map = "titanstrike", monster = "Titanic Destroyer",
            item = "Destroyer Essence", qty = 60 },
    })
    if not ok then return false, err end
    ok, err = ensureTitanPiece("Heroic Titan", 2154, "titanstrike", {
        { map = "titandrakath", monster = "Titan Drakath",
            item = "Titanic Tincture", qty = 40 },
    })
    if not ok then return false, err end
    return buyWithVouchers(2154, "titanstrike", TITAN_DRAKATH)
end

-- Fragments of the Lords A/B: the six Chaos Lord armors each side
-- drops permanently, merged at championdrakath shop 2055.
local function huntArmor(map, monster, item, cell, pad)
    if bot.inventory.owns(item) then return true end
    bot.drop.add(item)
    local ok, err
    if cell then
        ok, err = Shared.huntInCell(map, cell, pad or "Left", monster, item,
            1, { timeout = false })
    else
        ok, err = Shared.huntMonster(map, monster, item, 1,
            { timeout = false })
    end
    if not ok then return false, item .. " hunt failed: " .. tostring(err) end
    return true
end

local function huntVathArmor(item)
    if bot.inventory.owns(item) then return true end
    bot.drop.add(item)
    local started = engine.now()
    while not bot.inventory.owns(item) do
        if engine.now() - started >= 600000 then
            return false, item .. " hunt timed out in stalagbite"
        end
        if bot.cell() ~= "r2" then
            local called, arrived = pcall(bot.travel, "stalagbite", "r2", "Left")
            if not called or arrived == false then
                return false, "could not join stalagbite r2"
            end
            bot.checkpoint()
        end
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

local function ensureFragmentsA()
    if bot.inventory.owns("Fragments of the Lords A") then return true end
    bot.combat.rules("Escherion", "rules.escherion")
    local ok, err = huntArmor("escherion", "Escherion", "Escherion's Robe",
        "Boss", "Left")
    if not ok then return false, err end
    ok, err = huntVathArmor("Vath's Chaotic Dragonlord Armor")
    if not ok then return false, err end
    bot.combat.rules("Kitsune", "rules.kitsune")
    ok, err = huntArmor("kitsune", "Kitsune", "Chaos Shogun Armor",
        "Boss", "Left")
    if not ok then return false, err end
    ok, err = huntArmor("wolfwing", "Wolfwing", "Wolfwing Armor")
    if not ok then return false, err end
    ok, err = huntArmor("palooza", "Discordia", "Discordia Armor")
    if not ok then return false, err end
    pcall(require, "rules.ledgermayne")
    bot.combat.rules("Ledgermayne", "rules.ledgermayne")
    ok, err = huntArmor("ledgermayne", "Ledgermayne", "Ledgermayne")
    if not ok then return false, err end
    local bought, buyErr = Shared.buyAndWait(2055, "championdrakath",
        "Fragments of the Lords A")
    if not bought then return false, buyErr end
    return bot.inventory.owns("Fragments of the Lords A")
end

local function ensureFragmentsB()
    if bot.inventory.owns("Fragments of the Lords B") then return true end
    local ok, err = huntArmor("djinn", "Tibicenas", "Tibicenas")
    if not ok then return false, err end
    ok, err = huntArmor("dreamnexus", "Khasaanda", "Soul of Chaos Armor")
    if not ok then return false, err end
    ok, err = huntArmor("mqlesson", "Dragonoid", "Dragonoid of Hours")
    if not ok then return false, err end
    ok, err = huntArmor("timespace", "Chaos Lord Iadoa", "Iadoa")
    if not ok then return false, err end
    local updated, updateErr = Shared.updateChain(2814)
    if not updated then return false, updateErr end
    ok, err = huntArmor("stormtemple", "Chaos Lord Lionfang",
        "Chaos Lionfang Armor")
    if not ok then return false, err end
    ok, err = huntArmor("swordhavenfalls", "Chaos Lord Alteon",
        "Chaos Lord Alteon")
    if not ok then return false, err end
    ok, err = huntArmor("mirrorportal", "Chaos Lord Xiang", "Xiang Chaos",
        "r4", "Right")
    if not ok then return false, err end
    local bought, buyErr = Shared.buyAndWait(2055, "championdrakath",
        "Fragments of the Lords B")
    if not bought then return false, buyErr end
    return bot.inventory.owns("Fragments of the Lords B")
end

function M.stirringDiscord(reward)
    if reward == "None" then return true end
    local ok, err = ensureContract()
    if not ok then return false, err end
    if not chainDone(8998) then
        ok, err = experience(75)
        if not ok then return false, err end
    end
    -- Purification of Chaos (7158) shares the hunt; accepting it
    -- alongside is best-effort, its turn-in is not this script's.
    Shared.acceptQuest(7158, { skip_once = true })
    return farmQuest(8998, "Stirring Discord", {
        { map = "lagunabeach", monster = "Heart of Chaos",
            item = "Chaos Pirate Crew", qty = 1 },
        { map = "backroom", monster = "Book Wyrm",
            item = "Maledictus Magum", qty = 1 },
        { map = "wardwarf", monster = "Chaotic Draconian",
            item = "Chaotic Draconian Wings", qty = 1 },
        { map = "blindingsnow", cell = "r5", pad = "Spawn",
            item = "Shard of Chaos", qty = 100 },
        { map = "chaosboss", monster = "Ultra Chaos Warlord",
            item = "Chaotic War Essence", qty = 15 },
        { run = function()
            if bot.inventory.count(HELM) >= 1 then return true end
            if (bot.faction("Chaos Militia").rank or 0) < 5 then
                local ok, err = ChaosMilitia.main(5)
                if not ok then return false, err end
            end
            return Shared.buyAndWait(1383, "crownsreach", HELM)
        end },
    }, reward)
end

function M.inTheBeastsShadow(reward)
    if reward == "None" then return true end
    local ok, err = ensurePrevious(8998, M.stirringDiscord)
    if not ok then return false, err end
    if not chainDone(8999) then
        ok, err = experience(75)
        if not ok then return false, err end
    end
    return farmQuest(8999, "In The Beasts Shadow", {
        { map = "hydra", monster = "Hydra Head", item = "Hydra Armor", qty = 1 },
        { map = "roc", monster = "Rock Roc", item = "Mini Rock Roc", qty = 1 },
        { map = "odokuro", cell = "Boss", pad = "Right", monster = "O-dokuro",
            item = "O-dokuro on Your Back", qty = 1 },
        { map = "chaoscave", monster = "DracoWerePyre",
            item = "Burning Dragon Mace", qty = 1 },
        { map = "palooza", monster = "Pony Gary Yellow",
            item = "Mini Pony Gary Yellow", qty = 1 },
        { map = "elemental", monster = "Mana Golem", item = "Mana Golem", qty = 1 },
        { run = function() return Relic.farmRelics("Escherion", 13) end },
        { map = "mountdoomskull", cell = "b1", pad = "Left",
            item = "Fragment of Mount Doomskull", qty = 1000 },
    }, reward)
end

function M.uniqueQuarry(reward)
    if reward == "None" then return true end
    local ok, err = ensurePrevious(8999, M.inTheBeastsShadow)
    if not ok then return false, err end
    if not chainDone(9000) then
        ok, err = experience(75)
        if not ok then return false, err end
        ok, err = ensureFaceOfChaos()
        if not ok then return false, err end
        local updated, updateErr = Shared.updateChain(2804)
        if not updated then return false, updateErr end
    end
    return farmQuest(9000, "Unique Quarry", {
        { map = "chaoswar", cell = "r13", pad = "Left",
            item = "Chaos Tentacle", qty = 300 },
        { map = "sandcastle", monster = "Chaos Sphinx",
            item = "Chaos Sphinx", qty = 1 },
        { map = "deepchaos", monster = "Kathool",
            item = "Kathool Annihilator", qty = 1 },
        { map = "castleroof", monster = "Chaos Dragon",
            item = "Chaos Dragon Slayer", qty = 1 },
        { map = "mirrorportal", monster = "Chaos Harpy",
            item = "HarpyHunter", qty = 1 },
        { map = "orecavern", monster = "Naga Baas", item = "Naga Baas Pet", qty = 1 },
        { map = "venomvaults", monster = "Manticore",
            item = "Treasure Vault Key", qty = 1 },
        { buy = { shop = 585, map = "venomvaults", item = "Chaotic Manticore Head" } },
        { run = function() return ensureChaoroot() end },
    }, reward)
end

function M.waveringIllusions(reward)
    if reward == "None" then return true end
    local ok, err = ensurePrevious(9000, M.uniqueQuarry)
    if not ok then return false, err end
    if not chainDone(9001) then
        ok, err = experience(80)
        if not ok then return false, err end
        ok, err = sagaCall(function() return QueensSecrets.main() end,
            "Queen's Secrets story")
        if not ok then return false, err end
        if not bot.inventory.owns("Drakath Wings") then
            bot.drop.add("Drakath Wings")
            local hunted, huntErr = Shared.huntMonster("finalbattle",
                "Drakath", "Drakath Wings", 1, { timeout = false })
            if not hunted then return false, huntErr end
        end
        ok, err = ensureSupremeStaff()
        if not ok then return false, err end
    end
    return farmQuest(9001, "Wavering Illusions", {
        { map = "chaoscrypt", monster = "Chaorrupted Knight",
            item = "Chaos Gem", qty = 200 },
        { map = "chaoslab", monster = "Chaos Artix",
            item = "Chaorrupted Light of Destiny", qty = 1 },
        { map = "mqlesson", monster = "Dragonoid",
            item = "Dragonoid of Hours", qty = 1 },
        { map = "timespace", monster = "Chaos Lord Iadoa",
            item = "Chaorrupted Hourglass", qty = 30 },
        { map = "chaoskraken", monster = "Chaos Kraken",
            item = "Chaotic Invertebrae", qty = 20 },
        { run = function() return ensurePuppetMaster() end },
    }, reward)
end

function M.shadowsOfDisdain(reward)
    if reward == "None" then return true end
    local ok, err = ensurePrevious(9001, M.waveringIllusions)
    if not ok then return false, err end
    if not chainDone(9002) then
        ok, err = experience(95)
        if not ok then return false, err end
        ok, err = EternalDrakath.getDrakathTheEternal()
        if not ok then return false, "Drakath the Eternal: " .. tostring(err) end
        ok, err = ensureTitanDrakath()
        if not ok then return false, err end
    end
    return farmQuest(9002, "Shadows Of Disdain", {
        { map = "mountdoomskull", monster = "Chaos Spider",
            item = "Chaos War Medal", qty = 1000 },
        { map = "finalshowdown", monster = "Prince Drakath",
            item = "Drakath Pet", qty = 1 },
        { run = function() return ensureFragmentsA() end },
        { run = function() return ensureFragmentsB() end },
        { map = "ultradrakath", monster = "Champion of Chaos",
            item = "Trace of Chaos", qty = 13 },
        { buy = { shop = 2002, map = "transformation", item = "Chaorrupted Usurper" } },
    }, reward)
end

function M.persistingMayhem(reward)
    if reward == "None" then return true end
    local ok, err = ensurePrevious(9002, M.shadowsOfDisdain)
    if not ok then return false, err end
    if not chainDone(9003) then
        ok, err = experience(95)
        if not ok then return false, err end
    end
    return farmQuest(9003, "Persisting Mayhem", {
        { map = "ultradrakath", monster = "Champion of Chaos",
            item = "Trace of Chaos", qty = 13 },
    }, reward)
end

local QUEST_ORDER = {
    { id = 8998, label = "Stirring Discord", fn = "stirringDiscord",
        selectName = "Stirring Discord reward" },
    { id = 8999, label = "In The Beasts Shadow", fn = "inTheBeastsShadow",
        selectName = "In The Beasts Shadow reward" },
    { id = 9000, label = "Unique Quarry", fn = "uniqueQuarry",
        selectName = "Unique Quarry reward" },
    { id = 9001, label = "Wavering Illusions", fn = "waveringIllusions",
        selectName = "Wavering Illusions reward" },
    { id = 9002, label = "Shadows Of Disdain", fn = "shadowsOfDisdain",
        selectName = "Shadows Of Disdain reward" },
    { id = 9003, label = "Persisting Mayhem", fn = "persistingMayhem",
        selectName = "Persisting Mayhem reward" },
}

local function bankRewards(id)
    for _, name in ipairs(REWARDS[id]) do
        if bot.inventory.count(name) > 0 then
            bot.inventory.bankDeposit(name)
        end
    end
end

-- Runs the chain in order. opts.rewards maps quest id to "None",
-- "All" or a reward name (nil selects complete the quest once,
-- which is how the chain unlocks); opts.bankAfter banks each
-- quest's rewards after it finishes.
function M.getAll(opts)
    opts = opts or {}
    local rewards = opts.rewards or {}
    for _, quest in ipairs(QUEST_ORDER) do
        local reward = rewards[quest.id]
        if reward ~= "None" then
            say(quest.label .. " (" .. quest.id .. ")")
            local ok, err = M[quest.fn](reward)
            if not ok then
                return false, quest.label .. ": " .. tostring(err)
            end
            if opts.bankAfter then bankRewards(quest.id) end
        end
    end
    say("Hollowborn Envoy of Chaos chain complete")
    return true
end

M.getEnvoyOfChaos = M.getAll
M.acquire = M.getAll

function M.main()
    local getAll = input("Get all rewards", "Yes") ~= "No"
    local rewards = {}
    local any = false
    for _, quest in ipairs(QUEST_ORDER) do
        local selected = getAll and "All" or input(quest.selectName, "None")
        rewards[quest.id] = selected
        if selected ~= "None" then any = true end
    end
    if not any then
        say("all rewards set to None, nothing to do")
        return false
    end
    local ok, err = M.getAll({
        rewards = rewards,
        bankAfter = input("Bank rewards", "Yes") ~= "No",
    })
    if not ok then
        say(tostring(err))
        return false
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
