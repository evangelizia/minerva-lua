-- Deadly Duo: Meal Prep charges for 3 seconds (15 second cooldown),
-- then Dinner Time hits for 70% of the target's current HP and
-- Eating heals Deadly Duo for 33% of its max HP over 2 seconds, on
-- top of Body Slam every 6 seconds. The hit leaves roughly 30% HP,
-- so the poll tops up while Eating is up: ArchPaladin casts Hymn of
-- Light on the aura (the Skua InfernalArenaLW answer), and any class
-- with a Health Potion slotted drinks under 40% HP when that heal is
-- not there. Published with bot.combat.rules before the hunt.

local HEALTH_ID = 1749
local HYMN = "Hymn of Light"
local last_potion_attempt = 0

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
        engine.log("deadly-duo: " .. name .. " used the potion slot")
    elseif result ~= "cooldown" then
        engine.log("deadly-duo: " .. name
            .. " could not use the potion slot: " .. tostring(result))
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

local function classIs(wanted)
    local mine = tostring(engine.player.class or ""):lower()
        :gsub("[^%w]", "")
    return mine == wanted:lower():gsub("[^%w]", "")
end

local function poll()
    if bot.target and bot.target.id
        and bot.target:aura("Eating") ~= nil
        and classIs("ArchPaladin") then
        local hymn = bot.skill(HYMN)
        if hymn:ready() and hymn:affordable() then
            bot.combat.castNamed(HYMN, "m:" .. bot.target.id)
        end
    end
    if hurt(0.4) and healthSlotted() then
        drink()
    end
    return false
end

return {
    blockers = {
        {
            when = poll,
        },
    },
}
