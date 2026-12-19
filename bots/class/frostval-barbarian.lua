--- name: Frostval Barbarian Class
--- keywords: frostval barbarian, frost barbarian, frostvalbarbarian, class, frostvale, glacera, northstar, crypto token, infernal ice heart
--- select[Rank up to 10]: Yes, No

-- Frostval Barbarian class unlock, ported from
-- Seasonal/Frostvale/FrostvalBarbarian.cs (GetFB): the Glacera
-- Northstar story, then quest 6649 (Unleash the Frostvale
-- Barbarian) at frostdeep, whose turn-in pays the class.
-- Ingredients: Sword Of Hope bought at frostdeep shop 520,
-- Sassafras' War Helm off quest 2570 turn-ins, Fur Tuft off
-- quest 1513, Icy Holly off quest 6132, Glaceran Key off
-- Northstar's Karok (3971), and Infernal Ice Heart merged at
-- curio shop 1539 from Frozen Orbs off Wargoth and five Crypto
-- Tokens from the daily (bots/dailies/crypto-token). The
-- Frostvale seasonal maps only exist during the Frostvale
-- event, so the run stops when frostdeep cannot be joined.
--
-- Not ported, matching the other ports: Skua's class swaps
-- (fights use the equipped class, so bring a solo-capable
-- class for Karok and Wargoth), and the Frostvale IceRise /
-- Cold Wind Valley story chapters, which are assumed done --
-- quest 6132's own chain gate still applies, so a fresh
-- account stops at the Icy Holly step until Cold Wind Valley
-- is finished. The five Crypto Tokens gate a fresh account
-- to five daily runs.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Northstar = require("bots.story.glacera.03-northstar")
local CryptoToken = require("bots.dailies.crypto-token")
local RankUp = require("bots.farm.rank-up-class")

local LABEL = "Frostval Barbarian"
local CLASS_ITEM = 46249
local HEART_COST_TOKENS = 5

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function nameKey(text)
    return tostring(text or ""):lower()
end

-- Story modules raise on failure instead of answering false.
local function runStory(label, fn)
    local called, err = pcall(fn)
    if not called then
        return false, label .. " did not complete: " .. tostring(err)
    end
    return true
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

local function tokenCount()
    return bot.inventory.count("Crypto Token")
        + bot.inventory.count("Crypto Token", "bank")
end

-- The Frostvale maps only exist while the seasonal event runs;
-- a failed join there is the inactive signal.
local function frostvaleActive()
    local ok = pcall(bot.travel, "frostdeep")
    if not ok then return false end
    return bot.player.map ~= nil and nameKey(bot.player.map) == "frostdeep"
end

local function ensureSassafrasHelm()
    if bot.inventory.owns("Sassafras' War Helm") then return true end
    bot.drop.add("Sassafras' War Helm")
    for _ = 1, 20 do
        local q, err = Shared.acceptQuest(2570)
        if not q then return false, err end
        local ok, huntErr = Shared.huntMonster("newbie", "Slime",
            "Potent Dried Slime", 6, { timeout = false, quest = q })
        if not ok then return false, huntErr end
        local turned, turnErr = Shared.turnIn(q, {
            register_rewards = true, choice = "Sassafras' War Helm" })
        if not turned then return false, turnErr end
        if bot.inventory.owns("Sassafras' War Helm") then return true end
    end
    return false, "Sassafras' War Helm did not arrive after 20 turn-ins"
end

local function ensureIngredient(item, questId, steps)
    if bot.inventory.owns(item) then return true end
    local ok, err = Class.runQuest(questId, steps)
    if not ok then return false, err end
    if not bot.inventory.owns(item) then
        return false, item .. " did not arrive after quest " .. questId
    end
    return true
end

function M.getFrostvalBarbarian(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if bot.inventory.owns(CLASS_ITEM) then
        print(LABEL .. ": already owned")
        if rankUp and not RankUp.rankUpClass(LABEL, { label = LABEL }) then
            return false, LABEL .. " owned but rank 10 not reached"
        end
        return true
    end

    if not frostvaleActive() then
        print(LABEL .. ": Frostvale seasonal event is not active")
        return false, "Frostvale is not active (frostdeep unavailable)"
    end

    local ok, err = runStory("Northstar", function()
        return Northstar.main()
    end)
    if not ok then return false, err end

    -- Five Crypto Tokens merge the Infernal Ice Heart; the daily
    -- pays one a day, so a shortfall stops for the remaining days.
    bot.inventory.ensureBank()
    if tokenCount() < HEART_COST_TOKENS then
        CryptoToken.ensure()
        bot.inventory.ensureBank()
    end
    if tokenCount() < HEART_COST_TOKENS then
        local missing = HEART_COST_TOKENS - tokenCount()
        print(LABEL .. ": needs " .. HEART_COST_TOKENS
            .. " Crypto Tokens for Infernal Ice Heart (have "
            .. tokenCount() .. "); run the Crypto Token daily "
            .. missing .. " more day(s)")
        return false, "Crypto Token daily still needed: " .. missing
            .. " more day(s) for " .. HEART_COST_TOKENS .. " tokens"
    end

    local bought, buyErr = buyItem(520, "frostdeep", "Sword Of Hope", 1)
    if not bought then return false, buyErr end

    local helmOk, helmErr = ensureSassafrasHelm()
    if not helmOk then return false, helmErr end

    local furOk, furErr = ensureIngredient("Fur Tuft", 1513, {
        { map = "alpine", monster = "Wendigo", item = "Woebegone Wendigo",
          qty = 1 },
    })
    if not furOk then return false, furErr end

    local hollyOk, hollyErr = ensureIngredient("Icy Holly", 6132, {
        { map = "coldwindvalley", monster = "Snow Golem",
          item = "Elemental Ice", qty = 5 },
        { map = "coldwindvalley", collect = {
            { send = 5557, item = "Frostvale Holly", qty = 8 } } },
    })
    if not hollyOk then return false, hollyErr end

    local keyOk, keyErr = ensureIngredient("Glaceran Key", 3971, {
        { map = "northstar", monster = "Karok The Fallen",
          item = "Karok defeated", qty = 1 },
    })
    if not keyOk then return false, keyErr end

    if not bot.inventory.owns("Infernal Ice Heart") then
        local hunted, huntErr = Shared.huntMonster("frostvalfuture",
            "Wargoth the Frozen", "Frozen Orb", 5, { timeout = false })
        if not hunted then return false, huntErr end
        local heartOk, heartErr = buyItem(1539, "curio",
            "Infernal Ice Heart", 1)
        if not heartOk then return false, heartErr end
    end

    local turned, turnErr = Class.runQuest(6649, {}, {
        choice = LABEL, skipCompleted = false })
    if not turned then return false, turnErr end
    if not bot.inventory.owns(CLASS_ITEM) then
        return false, LABEL .. " did not arrive after turning in quest 6649"
    end
    print(LABEL .. ": acquired")

    if rankUp and not RankUp.rankUpClass(LABEL, { label = LABEL }) then
        return false, LABEL .. " acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getFrostvalBarbarian

function M.main()
    local ok, err = M.getFrostvalBarbarian({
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
