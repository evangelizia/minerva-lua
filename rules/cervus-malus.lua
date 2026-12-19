-- Cervus Malus: Contrarium lands every 10 seconds for 60% of the
-- target's current HP and cuts healing intake by 200% for 4 seconds, on
-- top of Bite damage and the Sanguis DoT. A potion drunk inside that
-- window heals for nothing, so the blocker poll below watches the aura
-- edge instead of any message text: when Contrarium falls off the
-- player and HP is low, the slotted potion goes in at full intake.
-- Published with bot.combat.rules before the Infernal Arena hunt.

local was_contrarium = false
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
        engine.log("cervus-malus: " .. name .. " used the potion slot")
    elseif result ~= "cooldown" then
        engine.log("cervus-malus: " .. name
            .. " could not use the potion slot: " .. tostring(result))
    end
end

local function poll()
    local auras = engine.player.auras or {}
    local contrarium_up = auras["Contrarium"] ~= nil
    if was_contrarium and not contrarium_up then
        -- The reduced-healing window just ended; top up now if hurt.
        local hp = engine.player.hp or 0
        local hp_max = engine.player.hp_max or 0
        if hp_max > 0 and hp < hp_max * 0.65 then
            drink()
        end
    end
    was_contrarium = contrarium_up
    return false
end

return {
    blockers = {
        {
            when = poll,
        },
    },
}
