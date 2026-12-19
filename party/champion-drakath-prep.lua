-- Party preparation for Champion Drakath: stock Health potions and
-- Potent Honor, drink this class's tonic and elixir if held, then
-- leave the Health Potion slotted for sustain (the rules slot Honor
-- at the Summoning Meteor channel for the burn window). Buffs from
-- the wiki: tonics are +20% stats for 15 minutes (Sage INT, Fate
-- LUCK, Mastery DEX, Might STR), elixirs are +20% damage/healing by
-- type (Malevolence magic, Battle physical, Divine healing), and
-- Potent Honor is +75% all damage for 35s via a Gold Voucher 500k
-- merge at Gebo (shop 395, the Dragon Runestone pattern). Stocking
-- Honor is best-effort. Missing class buffs are brewed through
-- bots/farm/potions in Buy mode (reagents bought at the Alchemy
-- Academy, runestones via vouchers) when Alchemy/Good rep is already
-- 10, so the phase never burns its timeout on rep farming; the
-- brewable Potent elixir variants stand in for the plain ones, whose
-- Gebo rows vary too much to buy blindly.

local Voucher = require("lib.gold-voucher")
local Potions = require("bots.farm.potions")

local HEALTH_ID = 1749
local HEALTH_SHOP = 1100
local HEALTH_MAP = "embersea"
local HEALTH_STOCK = 25
local HONOR = "Potent Honor Potion"
local HONOR_STOCK = 5
local GEBO_SHOP = 395
local GEBO_MAP = "alchemyacademy"

local CLASS_BUFFS = {
    archpaladin = { "Sage Tonic", "Potent Malevolence Elixir" },
    stonecrusher = { "Sage Tonic", "Potent Malevolence Elixir" },
    lordooforder = { "Fate Tonic", "Potent Malevolence Elixir" },
    voidhighlord = { "Potent Battle Elixir" },
    navalcommander = { "Potent Battle Elixir" },
    legionpaladin = { "Potent Battle Elixir" },
    legionrevenant = { "Might Tonic", "Potent Battle Elixir" },
    kingsecho = { "Sage Tonic", "Potent Malevolence Elixir" },
}
local DEFAULT_BUFFS = { "Potent Malevolence Elixir" }
local SCROLL = "Scroll of Enrage"
local SCROLL_STOCK = 5

local function classKey(class)
    return tostring(class or ""):lower():gsub("[^%w]", "")
end

local function slottedId()
    local slotted = engine.inventory.potion
    return slotted and slotted.item_id or nil
end

local function slottedName()
    local slotted = engine.inventory.potion
    return slotted and slotted.name or nil
end

local function stockHealth()
    if bot.inventory.count(HEALTH_ID) >= HEALTH_STOCK then return end
    local bought, buyErr = bot.shop(HEALTH_SHOP, HEALTH_MAP)
        :buyId(HEALTH_ID, HEALTH_STOCK)
    if not bought then
        error("Health Potion purchase failed: " .. tostring(buyErr))
    end
    local spent = 0
    while bot.inventory.count(HEALTH_ID) < HEALTH_STOCK do
        if spent >= 10000 then
            error("Health Potion did not arrive in the bag")
        end
        spent = spent + engine.wait(100)
    end
end

local function stockHonor()
    if bot.inventory.count(HONOR) >= HONOR_STOCK then return end
    local voucherOk, voucherErr = Voucher.buy("500k", 1)
    if not voucherOk then
        print("Champion Drakath prep: could not buy Gold Voucher 500k ("
            .. tostring(voucherErr) .. "), skipping Honor stock")
        return
    end
    local bought, buyErr = bot.shop(GEBO_SHOP, GEBO_MAP):buy(HONOR, HONOR_STOCK)
    if not bought then
        print("Champion Drakath prep: could not buy " .. HONOR .. ": "
            .. tostring(buyErr) .. ", skipping Honor stock")
        return
    end
    local spent = 0
    while bot.inventory.count(HONOR) < HONOR_STOCK do
        if spent >= 10000 then
            print("Champion Drakath prep: " .. HONOR
                .. " did not arrive, skipping Honor stock")
            return
        end
        spent = spent + engine.wait(100)
    end
end

-- Slots an item by name without using it (the slot call answers
-- "wait" right after equipping), then waits out the slot lockdown.
local function slotOnly(name)
    if slottedName() == name then return end
    bot.combat.potion(name)
    engine.wait(5200)
end

local function drinkSlotted()
    local deadline = engine.now() + 8000
    local result
    while true do
        local ok, value = pcall(bot.combat.potion)
        result = ok and value or tostring(value)
        if result ~= "wait" or engine.now() >= deadline then break end
        engine.wait(100)
    end
    return result
end

-- Brewing inside the phase must not trigger potions.lua's rep farming
-- (Alchemy/Good to 10), which can blow the phase timeout on a fresh
-- account; brew only when the ranks are already there.
local function repReady()
    local alchemy = bot.faction("Alchemy")
    local good = bot.faction("Good")
    return alchemy and (alchemy.rank or 0) >= 10
        and good and (good.rank or 0) >= 10
end

local function drinkBuff(name)
    if bot.inventory.count(name) < 1 then
        if not repReady() then
            print("Champion Drakath prep: " .. name
                .. " not held and Alchemy/Good rep below 10,"
                .. " skipping brew (stock it at Gebo, Alchemy Academy)")
            return
        end
        local callOk, brewed, brewErr = pcall(function()
            return Potions.brew(name, 1, { buyReagents = true })
        end)
        if not (callOk and brewed) then
            print("Champion Drakath prep: brewing " .. name
                .. " failed (" .. tostring(brewErr or brewed)
                .. "), skipping buff")
            return
        end
    end
    slotOnly(name)
    local result = drinkSlotted()
    if result ~= "sent" and result ~= "cooldown" then
        print("Champion Drakath prep: " .. name
            .. " could not be drunk: " .. tostring(result))
    end
end

return {
    step = function()
        stockHealth()
        stockHonor()
        if bot.inventory.count(SCROLL) < SCROLL_STOCK then
            print("Champion Drakath prep: only "
                .. bot.inventory.count(SCROLL) .. " Scrolls of Enrage"
                .. " held (tank taunts want "
                .. SCROLL_STOCK .. "+, craft at Spellcraft)")
        end
        local buffs = CLASS_BUFFS[classKey(engine.player.class)]
            or DEFAULT_BUFFS
        for _, name in ipairs(buffs) do
            drinkBuff(name)
        end
        -- Leave Health slotted for sustain; the rules swap Honor in
        -- at the Summoning Meteor channel.
        if slottedId() ~= HEALTH_ID then
            bot.combat.potion(HEALTH_ID)
            engine.wait(5200)
        end
        return "ready"
    end,
}
