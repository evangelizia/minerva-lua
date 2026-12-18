--- name: Lord of Order Class
--- keywords: lord of order, loo, class, daily, mirror realm, xing, xang, kitsune

-- Lord of Order class unlock, ported from Dailies/LordOfOrder.cs (GetLoO).
-- A chain of 10 daily quests (7156-7165, slot 327 values 1-10): one quest
-- completes per run, and the next only unlocks after the daily reset, so
-- the class takes 10 days of runs. Each run does the first unfinished quest
-- and stops; running it again the same day ends at the accept refusal.
-- The Final Challenge (7165) turns in on the Lord of Order class itself
-- (item 50741) out of its choice rewards.

-- Reused instead of reimplemented: leveling to 50 (bots/farm/leveling), the
-- Citadel storyline and Polish's Citadel Ruins quests for Mage's Gratitude
-- (bots/story/nation/tercessuinotlim ensureCitadel, then
-- bots/story/nation/citadel-ruins polishCitadelRuins), the Tercessuinotlim
-- unlock behind shop 1951 (same tercessuinotlim module), DragonFable
-- Origins for 7160 (bots/story/dragonfable-origins), Fishing rank 7 for
-- 7164 (bots/rep/fishing), and the Kitsune boss rules
-- (rules/kitsune, published before the 7160 Kitsune hunt).

-- Not ported, matching the other class ports: Skua's EquipClass(Solo/Farm)
-- swaps, boosts and GearStore/enhance handling (fights use the equipped
-- class, so bring a solo-capable class for the bosses and expect the bulk
-- hunts to run on it too), KillXiang's auto-equip of Dragon of Time/Healer
-- before Ultra Xiang, and the final RankUpClass (ranking the new class to
-- 10 is a separate CP farm). Shop buys need the gold already held.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local CitadelRuins = require("bots.story.nation.citadel-ruins")
local DragonFableOrigins = require("bots.story.dragonfable-origins")
local Fishing = require("bots.rep.fishing")
local Leveling = require("bots.farm.leveling")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")

local CLASS = "Lord of Order"
local CLASS_ITEM = 50741
local LEVEL = 50
local FIRST_QUEST = 7156
local LAST_QUEST = 7165

local function chainCompleted(q)
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return q.isCompleted() end
    return bot.questValue(data.slot) >= (data.value or 0)
end

-- Skua sends UpdateQuest before the Lionfang and Gaiazor hunts so their
-- chains open; only move the chain slot forward.
local function updateChain(questId)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        print("Lord of Order: quest " .. questId .. " did not load: " .. tostring(why))
        return false
    end
    local data = q.data()
    if not data or not data.slot or not data.value then
        print("Lord of Order: quest " .. questId .. " has no chain slot")
        return false
    end
    if bot.questValue(data.slot) >= data.value then return true end
    engine.send("updateQuest", data.slot, data.value)
    if not q.waitChain(3000) then
        print("Lord of Order: quest " .. questId .. " chain value did not update")
    end
    return true
end

local function buy(shopId, map, item, qty)
    if bot.inventory.count(item) >= (qty or 1) then return true end
    local called, bought, err = pcall(function()
        return bot.shop(shopId, map):buy(item, qty or 1)
    end)
    if not called then
        return false, "shop " .. shopId .. " failed: " .. tostring(bought)
    end
    if not bought then
        return false, "could not buy " .. item .. ": " .. tostring(err)
    end
    if not Shared.waitFor(item, qty or 1, { timeout = 5000 }) then
        return false, item .. " did not arrive after buying it"
    end
    return true
end

-- Skua banks each done quest's rewards (except the class on 7165).
local function bankRewards(q, keep, choice)
    local data = q.data()
    local rewards = data and data.reward_items and data.reward_items.itemsS
    for _, reward in ipairs(rewards or {}) do
        if not reward.coins and reward.name ~= keep
            and bot.inventory.count(reward.item_id) > 0 then
            bot.inventory.bankDeposit(reward.item_id)
        end
    end
    if choice and keep ~= engine.inventory.nameOf(choice)
        and bot.inventory.count(choice) > 0 then
        bot.inventory.bankDeposit(choice)
    end
end

-- Runs one quest: accept, then its steps in order (hunts, collects, or a
-- `run` function), then turn it in. Hunts never time out: these chains are
-- long with low-rate drops, and a timed-out hunt would abandon the quest
-- mid-way. `opts.choice` picks the turn-in reward; `opts.keep` exempts one
-- reward name from banking.
local function runQuest(id, steps, opts)
    opts = opts or {}
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if chainCompleted(q) then
        print("Lord of Order: quest " .. id .. " is already completed")
        return true
    end
    local accepted, acceptErr = Shared.acceptQuest(id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. id .. " did not accept: "
                .. tostring(acceptErr)
        end
        return true
    end
    q = accepted
    for _, step in ipairs(steps or {}) do
        local ok, err
        if step.run then
            ok, err = step.run()
        elseif step.collect then
            ok, err = Shared.collectMapItems(step.map, step.collect)
        else
            ok, err = Shared.huntItem(step.map, step, { timeout = false })
        end
        if not ok then
            return false, "quest " .. id .. " " .. tostring(err or "step failed")
        end
    end
    local choice = opts.choice
    if choice == nil then choice = q.rewardChoice() end
    local turned, turnErr = Shared.turnIn(q,
        { choice = choice, register_rewards = true })
    if not turned then
        return false, "quest " .. id .. " turn-in failed: " .. tostring(turnErr)
    end
    bankRewards(q, opts.keep, choice)
    local data = q.data()
    if data and data.slot and data.slot > 0 and not chainCompleted(q) then
        if not q.waitChain() then
            return false, "quest " .. id .. " did not advance its chain slot"
        end
    end
    return true
end

local function ensureCitadelPolish()
    if not Tercessuinotlim.ensureCitadel() then
        return false, "Murry's quest chain did not complete"
    end
    local ok, err = pcall(function() CitadelRuins.polishCitadelRuins() end)
    if not ok then return false, tostring(err) end
    if not bot.inventory.owns("Mage's Gratitude") then
        return false, "Mage's Gratitude did not arrive from quest 6182"
    end
    return true
end

local function ensureTercessUnlocked()
    if Tercessuinotlim.ensureUnlocked() then return true end
    return false, "Tercessuinotlim did not unlock"
end

local function ensureDragonFableOrigins()
    local ok, err = pcall(function() DragonFableOrigins.main() end)
    if not ok then return false, tostring(err) end
    return err ~= false
end

local function ensureFishing7()
    if Fishing.main(7) then return true end
    return false, "Fishing did not reach rank 7"
end

local function ensureKitsuneBlade()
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

local function ensureIceKatana()
    if bot.inventory.count("Ice Katana") >= 1 then return true end
    return runQuest(6319, {
        { map = "drakonnan", monster = "Living Fire",
            item = "Inferno Heart", qty = 1 },
    })
end

local function ensureChaoroot()
    return buy(1951, "tercessuinotlim", "Chaoroot", 15)
end

-- The 10 daily quests, in chain order. Skua pins public difficult rooms
-- for Gaiazor, Desolich and Champion of Chaos; bot.travel joins the
-- configured room (private with ALWAYS PRIVATE ROOM on).
local QUESTS = {
    [7156] = {
        { map = "watchtower", monster = "Chaorrupted Knight",
            item = "Pristine Blades of Order", qty = 1 },
        { run = function() return buy(1221, "dreadrock", "Dreadrock Donation Receipt") end },
        { map = "deadmoor", monster = "Banshee Mallora",
            item = "Deadmoor Spirits Helped", qty = 1 },
        { run = ensureCitadelPolish },
        { run = function() return buy(614, "ravenscar", "Ravenscar's Truth") end },
    },
    [7157] = {
        { map = "dwarfprison", monster = "Warden Elfis",
            item = "Warden Elfis Detained", qty = 1 },
        { map = "prison", monster = "Piggy Drake",
            item = "Piggy Drake Punished", qty = 1 },
        { map = "mysteriousdungeon", monster = "Mysterious Stranger",
            item = "Mysterious Stranger Foiled", qty = 1 },
        { map = "dreammaster", monster = "Calico Cobby",
            item = "Calico Cobby Crushed", qty = 1 },
    },
    [7158] = {
        { run = ensureTercessUnlocked },
        { run = ensureChaoroot },
        { map = "chaosboss", monster = "Ultra Chaos Warlord",
            item = "Chaotic War Essence", qty = 15 },
        { map = "shadowgates", monster = "Chaorruption",
            item = "Chaorrupting Particles", qty = 15 },
        { run = function() return updateChain(2814) end },
        { map = "stormtemple", monster = "Chaos Lord Lionfang",
            item = "Purified Raindrop", qty = 45 },
    },
    [7159] = {
        { map = "gaiazor", monster = "Gaiazor",
            item = "Gaiazor's Cornerstone", qty = 1 },
        { run = function()
            if not updateChain(4361) then return false end
            bot.wait(2000)
            return true
        end },
        { map = "treetitanbattle", monster = "Dakka the Dire Dragon",
            item = "Dakka's Crystal", qty = 1 },
        { map = "andre", monster = "Giant Necklace",
            item = "Andre's Necklace Fragment", qty = 1 },
        { map = "desolich", monster = "Desolich",
            item = "Desolich's Skull", qty = 1 },
    },
    [7160] = {
        { run = ensureKitsuneBlade },
        { map = "ledgermayne", monster = "Ledgermayne",
            item = "The Supreme Arcane Staff", qty = 1 },
        { map = "mqlesson", monster = "Dragonoid",
            item = "Dragonoid of Hours", qty = 1 },
        { map = "maxius", collect = {
            { send = 5470, item = "Safiria's Spirit Orb", qty = 1 },
        } },
        { run = ensureDragonFableOrigins },
        { run = ensureIceKatana },
    },
    [7161] = {
        { map = "elemental", monster = "Tree of Destiny",
            item = "Unity of Life", qty = 1 },
        { map = "orchestra", monster = "Faust",
            item = "Harmony of Solace", qty = 1 },
        { map = "cathedral", monster = "Pactagonal Knight",
            item = "Teamwork Observed", qty = 100 },
        { map = "goose", monster = "Queen's ArchSage",
            item = "Scroll of Enchantment", qty = 1 },
    },
    [7162] = {
        { map = "newfinale", monster = "Alliance Healer",
            item = "Acolyte's Braille", qty = 1 },
        { map = "wardwarf", monster = "Drow Assassin",
            item = "Suppressed Drows", qty = 50 },
        { map = "warundead", monster = "Skeletal Fire Mage",
            item = "Suppressed Undead", qty = 50 },
        { map = "warhorc", monster = "Horc Warrior",
            item = "Suppressed Horcs", qty = 50 },
        { map = "weaverwar", monster = "Weaver Queen's Hound",
            item = "Suppressed Weavers", qty = 50 },
        { map = "extriki", monster = "Extriki",
            item = "Strength of Resilience", qty = 1 },
    },
    [7163] = {
        { map = "elfhame", monster = "Guardian Spirit",
            item = "Law of Nature", qty = 1 },
        { map = "deepchaos", monster = "Kathool",
            item = "Law of Time", qty = 1 },
        { map = "necrocavern", monster = "ShadowStone Support",
            item = "Law of Gravity", qty = 1 },
        { map = "blackholesun", monster = "Reflecteract",
            item = "Law of Relativity", qty = 1 },
        { map = "thunderfang", monster = "Tonitru",
            item = "Law of Conservation of Energy", qty = 1 },
        { map = "lair", monster = "Red Dragon",
            item = "Law of Low Drop Rates", qty = 100 },
    },
    [7164] = {
        { map = "doomvaultb", cell = "r26", pad = "Left",
            monster = "Undead Raxgore", item = "Weapon Imprint", qty = 15 },
        { run = ensureFishing7 },
        { run = function() return buy(363, "greenguardwest", "Lure of Order") end },
        { map = "mirrorportal", cell = "r6", pad = "Right",
            monster = "Ultra Xiang", item = "Quixotic Mana Essence", qty = 10 },
        { map = "yasaris", monster = "Serepthys",
            item = "Inversion Infusion", qty = 5 },
    },
}

local function stop(ok, err)
    if not ok then
        print("Lord of Order: " .. tostring(err or "stage failed"))
        print("Lord of Order: not acquired")
    end
    return ok
end

function M.main()
    if bot.inventory.owns(CLASS) then
        print("Lord of Order: already owned")
        return true
    end
    if not stop(Leveling.main(LEVEL)) then return false end

    for id = FIRST_QUEST, LAST_QUEST do
        local q = bot.quest(id)
        if chainCompleted(q) then
            -- Skipped quests stay skipped; the daily chain advances on
            -- later runs.
        elseif id == LAST_QUEST then
            if not stop(runQuest(id, {
                { map = "ultradrakath", monster = "Champion of Chaos",
                    item = "Champion of Chaos Confronted", qty = 1 },
            }, { choice = CLASS, keep = CLASS })) then
                return false
            end
            local spent = 0
            while not bot.inventory.owns(CLASS_ITEM) and spent < 5000 do
                spent = spent + bot.wait(250)
            end
            if not bot.inventory.owns(CLASS_ITEM) then
                return stop(false, "the class did not arrive after turning in 7165")
            end
        else
            if not stop(runQuest(id, QUESTS[id])) then return false end
            print("Lord of Order: quest " .. id .. " complete. This is a daily"
                .. " chain; the next quest unlocks after the daily reset.")
            return true
        end
    end
    print("Lord of Order: acquired")
    return true
end

M.getLoO = M.main

if IS_MAIN then
    M.main()
end

return M
