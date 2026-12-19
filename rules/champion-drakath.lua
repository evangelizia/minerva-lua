-- Champion Drakath: autos apply Chaorrupted (double damage taken) and
-- stack boss damage amp at every 2M HP lost; at 2M HP he channels
-- Summoning Meteor for 20 seconds with +750% damage taken, then casts
-- a fatal Meteor. The reaction swaps the slotted Health Potion for
-- Potent Honor (+75% damage, 35s) at the channel start and drinks it
-- for the burn window; the poll (party-wide) sustains on Health under
-- 40% HP and lets the elected tank re-taunt when the boss is on
-- somebody else (Legion Paladin Focus skill, otherwise a Scroll of
-- Enrage through the potion slot). Prep (party/champion-drakath-prep)
-- stocks both potions, drinks class tonic/elixir buffs, and leaves
-- Health slotted. Published with bot.combat.rules before the hunt.

local HEALTH_ID = 1749
local HONOR = "Potent Honor Potion"
local last_potion_attempt = 0
local last_named_potion_attempt = 0
local honor_drunk = false

local function drink()
    local now = engine.now()
    if now - last_potion_attempt < 1500 then return end
    last_potion_attempt = now
    local result
    local deadline = now + 4000
    while true do
        local ok, value = pcall(bot.combat.potion)
        result = ok and value or ("error: " .. tostring(value))
        if result ~= "wait" or engine.now() >= deadline then break end
        engine.wait(100)
    end
    local name = tostring(engine.player.name)
    if result == "sent" then
        engine.log("champion-drakath: " .. name .. " used the potion slot")
    elseif result ~= "cooldown" then
        engine.log("champion-drakath: " .. name
            .. " could not use the potion slot: " .. tostring(result))
    end
end

-- Slot the named potion and drink it, retrying through the 5 s slot
-- lockdown the swap itself starts.
local function drinkItem(name)
    local now = engine.now()
    if now - last_named_potion_attempt < 1500 then return end
    last_named_potion_attempt = now
    local result
    local deadline = now + 8000
    while true do
        local ok, value = pcall(bot.combat.potion, name)
        result = ok and value or ("error: " .. tostring(value))
        if result ~= "wait" or engine.now() >= deadline then break end
        engine.wait(100)
    end
    local player = tostring(engine.player.name)
    if result == "sent" then
        engine.log("champion-drakath: " .. player .. " drank " .. name)
    elseif result ~= "cooldown" then
        engine.log("champion-drakath: " .. player
            .. " could not drink " .. name .. ": " .. tostring(result))
    end
end

local function hurt(fraction)
    local hp = engine.player.hp or 0
    local hp_max = engine.player.hp_max or 0
    return hp_max > 0 and hp < hp_max * fraction
end

local function healthSlotted()
    local slotted = engine.inventory.potion
    return slotted ~= nil and slotted.item_id == HEALTH_ID
end

local TANK_PRIORITY = { "StoneCrusher", "ArchPaladin", "Legion Paladin",
    "Legion Revenant", "King's Echo" }
local FOCUS_SKILL = "Incantation of Sin"
local SCROLL = "Scroll of Enrage"
local SCROLL_CD_MS = 20000
local last_scroll_use = -1000000000
local scroll_slotted_at = nil

local function classIs(wanted)
    local mine = tostring(engine.player.class or ""):lower()
        :gsub("[^%w]", "")
    return mine == wanted:lower():gsub("[^%w]", "")
end

-- Taunt duty for the elected tank: Legion Paladin keeps its boss
-- focused with Incantation of Sin while Spirits are up; any other
-- elected tank uses a Scroll of Enrage through the potion slot
-- (slot, wait out the lockdown, use, then re-slot Health).
local function tauntDuty()
    local elected = bot.party.elect(TANK_PRIORITY)
    if not elected or elected.name ~= engine.player.name then return end
    if not bot.target or not bot.target.id or bot.targetingMe() then
        return
    end
    local auras = engine.player.auras or {}
    if classIs("Legion Paladin") and auras["Spirits"] ~= nil
        and bot.skill(FOCUS_SKILL):ready() then
        bot.combat.castNamed(FOCUS_SKILL, "m:" .. bot.target.id)
        return
    end
    if bot.inventory.count(SCROLL) < 1 then return end
    local now = engine.now()
    if now - last_scroll_use < SCROLL_CD_MS then return end
    local slotted = engine.inventory.potion
    if slotted and slotted.name == SCROLL then
        if not scroll_slotted_at then
            scroll_slotted_at = now
        elseif now - scroll_slotted_at >= 5000 then
            local ok, value = pcall(bot.combat.potion)
            local result = ok and value or tostring(value)
            if result == "sent" then
                last_scroll_use = now
                scroll_slotted_at = nil
                pcall(bot.combat.potion, HEALTH_ID)
            end
        end
    else
        local ok, value = pcall(bot.combat.potion, SCROLL)
        if ok and value == "wait" then
            scroll_slotted_at = now
        end
    end
end

local function poll()
    -- A fresh attempt (boss back near full after a wipe) re-arms Honor.
    if bot.target and bot.target.hp_max and bot.target.hp
        and bot.target.hp > bot.target.hp_max * 0.9 then
        honor_drunk = false
    end
    if hurt(0.4) and healthSlotted() then
        drink()
    end
    tauntDuty()
    return false
end

return {
    reactions = {
        {
            text = "I WILL NOT LOSE EVERYTHING! NOT AGAIN!",
            action = function()
                if not honor_drunk then
                    honor_drunk = true
                    drinkItem(HONOR)
                end
            end,
        },
    },
    blockers = {
        {
            when = poll,
            party = true,
        },
    },
}
