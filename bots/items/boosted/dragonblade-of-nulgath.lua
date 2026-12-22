--- name: DragonBlade of Nulgath
--- keywords: dragonblade of nulgath, dbon, ebony dragonblade, nulgath, behemoth blade, twisted items, dragonfire, crimson plate, nation
--- select[Blade]: Auto, DragonBlade of Nulgath, Ebony DragonBlade of Nulgath

-- DragonBlade of Nulgath, ported from Nation/Various/DragonBlade[mem].cs
-- (GetDragonBlade, BehemothBladeof) and its Ebony wrapper in
-- Seasonal/BlackFriday/EbonyDragonBladeOfNulgath.cs. Member-only:
-- quest 766 (Demanding Items of Nulgath) takes the Behemoth Blade
-- of Shadow and of Light (Basic War Sword + Steel Afterlife +
-- Combat Trophies at the PvP Trophy Shop, battleon 222; each
-- Behemoth Blade merge consumes its sword and afterlife, so the
-- pair is bought twice), the three Twisted Items from quest 765
-- turn-ins (Totem of Nulgath x3 from bots/farm/nation/totem-of-nulgath
-- plus a Skull Warrior Rune per turn-in), Totem x3 more, and a
-- Legion Fenrir Rune. Costs cross-checked against the wiki item
-- pages (50/50/500 Combat Trophies).
--
-- Auto reads quest 766's live rewards: while the seasonal Ebony
-- reward is offered (November-December), the turn-in choice is
-- the Ebony DragonBlade instead. Selecting Ebony directly runs
-- Skua's wrapper instead: Diamond of Nulgath x100 through
-- bots/farm/nation/nulgath-larvae, ensure the DragonBlade, then
-- buy the Ebony blade at shop 456 in evilwarnul.
--
-- Not ported: the Bludrut Brawl PvP trophy farm itself (as in
-- bots/join-legion): the script withdraws banked trophies and
-- stops with a clear line when the held count is short, so farm
-- Combat Trophies in the Brawl first, then rerun. Skua's solo
-- class swap for the trophy farm is moot with it.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Larvae = require("bots.farm.nation.nulgath-larvae")

local LABEL = "DragonBladeOfNulgath"
local BLADE = "DragonBlade of Nulgath"
local EBONY = "Ebony DragonBlade of Nulgath"
local TROPHY = "Combat Trophy"
local TROPHY_SHOP = 222
local TROPHY_MAP = "battleon"
local TWISTED = {
    "DragonFire of Nulgath",
    "Crimson Plate of Nulgath",
    "Crimson Face Plate of Nulgath",
}

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owns(item)
    return bot.inventory.owns(item)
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

-- The Bludrut Brawl PvP trophy farm is not ported (see the
-- header); trophies in the bank are drawn into the bag first.
local function farmTrophies(quant)
    Shared.withdrawBank(TROPHY)
    local held = bot.inventory.count(TROPHY)
    if held >= quant then return true end
    print(LABEL .. ": need " .. quant .. " Combat Trophy, holding " .. held
        .. "; farm them in the Bludrut Brawl PvP first, then rerun")
    return false
end

local function accept(id)
    local q, err = Shared.acceptQuest(id)
    if not q then
        print(LABEL .. ": quest " .. id .. " did not accept: " .. tostring(err))
        return nil, err
    end
    return q
end

function M.behemothBlade(blade)
    local name = "Behemoth Blade of " .. blade
    if owns(name) then
        print(LABEL .. ": " .. name .. " already owned")
        return true
    end
    if not owns("Basic War Sword") then
        if not farmTrophies(50) then return false end
        local ok, err = buyItem(TROPHY_SHOP, TROPHY_MAP, "Basic War Sword", 1)
        if not ok then
            print(LABEL .. ": " .. tostring(err))
            return false
        end
    end
    if not owns("Steel Afterlife") then
        if not farmTrophies(50) then return false end
        local ok, err = buyItem(TROPHY_SHOP, TROPHY_MAP, "Steel Afterlife", 1)
        if not ok then
            print(LABEL .. ": " .. tostring(err))
            return false
        end
    end
    if not farmTrophies(500) then return false end
    local ok, err = buyItem(TROPHY_SHOP, TROPHY_MAP, name, 1)
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end
    print(LABEL .. ": " .. name .. " acquired")
    return true
end

local function targetBlade(forceRegular)
    if forceRegular then return BLADE end
    local q = bot.quest(766)
    local known = q.ensureKnown()
    if not known then return BLADE end
    local data = q.data()
    local choices = data and data.reward_items and data.reward_items.itemsC
    for _, reward in ipairs(choices or {}) do
        if reward.name == EBONY then return EBONY end
    end
    return BLADE
end

local function firstMissingTwisted()
    for _, item in ipairs(TWISTED) do
        if not owns(item) then return item end
    end
    return nil
end

function M.getDragonBlade(forceRegular)
    local target = targetBlade(forceRegular)
    if owns(target) then
        print(LABEL .. ": " .. target .. " already owned")
        return true
    end
    if not engine.player.upgraded then
        print(LABEL .. ": not a member, cannot get DragonBlade of Nulgath")
        return false
    end
    print(LABEL .. ": farming " .. target)
    local q766 = accept(766)
    if not q766 then return false end
    if not M.behemothBlade("Shadow") then return false end
    if not M.behemothBlade("Light") then return false end

    while firstMissingTwisted() do
        local missing = firstMissingTwisted()
        local q765 = accept(765)
        if not q765 then return false end
        local farmed, farmErr = Totem.farm(3)
        if not farmed then
            print(LABEL .. ": Totem of Nulgath farm failed: " .. tostring(farmErr))
            return false
        end
        local hunted, huntErr = Shared.huntItem("underworld", {
            monster = "Skull Warrior", item = "Skull Warrior Rune", qty = 1,
        }, { timeout = false, quest = q765 })
        if not hunted then
            print(LABEL .. ": Skull Warrior Rune hunt failed: " .. tostring(huntErr))
            return false
        end
        local turned, turnErr = Shared.turnIn(q765, {
            choice = missing, register_rewards = true })
        if not turned then
            print(LABEL .. ": quest 765 turn-in failed: " .. tostring(turnErr))
            return false
        end
        if not Shared.waitFor(missing, 1, { timeout = 5000 }) then
            print(LABEL .. ": " .. missing .. " did not arrive after quest 765")
            return false
        end
    end

    local farmed, farmErr = Totem.farm(3)
    if not farmed then
        print(LABEL .. ": Totem of Nulgath farm failed: " .. tostring(farmErr))
        return false
    end
    local hunted, huntErr = Shared.huntItem("underworld", {
        monster = "Legion Fenrir", item = "Legion Fenrir Rune", qty = 1,
    }, { timeout = false, quest = q766 })
    if not hunted then
        print(LABEL .. ": Legion Fenrir Rune hunt failed: " .. tostring(huntErr))
        return false
    end
    local turned, turnErr = Shared.turnIn(q766, {
        choice = target, register_rewards = true })
    if not turned then
        print(LABEL .. ": quest 766 turn-in failed: " .. tostring(turnErr))
        return false
    end
    if not owns(target) then
        if not Shared.waitFor(target, 1, { timeout = 5000 }) then
            print(LABEL .. ": " .. target .. " did not arrive after quest 766")
            return false
        end
    end
    print(LABEL .. ": acquired")
    return true
end

function M.ebonyDbon()
    if owns(EBONY) then
        print(LABEL .. ": " .. EBONY .. " already owned")
        return true
    end
    if not engine.player.upgraded and not owns(BLADE) then
        print(LABEL .. ": must be a member to farm DragonBlade of Nulgath"
            .. " (required to merge the Ebony DragonBlade)")
        return false
    end
    print(LABEL .. ": farming Diamond of Nulgath to 100")
    local farmed, farmErr = Larvae.farm("Diamond of Nulgath", 100)
    if not farmed then
        print(LABEL .. ": Diamond of Nulgath farm failed: " .. tostring(farmErr))
        return false
    end
    if not owns(BLADE) and not M.getDragonBlade(true) then
        return false
    end
    local bought, buyErr = buyItem(456, "evilwarnul", EBONY, 1)
    if not bought then
        print(LABEL .. ": " .. tostring(buyErr))
        return false
    end
    print(LABEL .. ": acquired")
    return true
end

function M.main(blade)
    local selected = blade or input("Blade", "Auto")
    if selected == EBONY then
        return M.ebonyDbon()
    elseif selected == BLADE then
        return M.getDragonBlade(true)
    end
    return M.getDragonBlade(false)
end

if IS_MAIN then
    M.main()
end

return M
