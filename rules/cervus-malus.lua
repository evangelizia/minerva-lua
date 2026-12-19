-- Cervus Malus: Contrarium lands every 10 seconds for 60% of the
-- target's current HP and inverts healing for 4 seconds ("Cervus Malus
-- inverts your healing!"), on top of Bite damage and the Sanguis DoT.
-- Inverted healing damages the player, so rotation heals must not fire
-- inside the window: the blocker poll below holds attacks while the
-- aura is up, and drinks the slotted potion on the falling edge, when
-- healing intake is whole again. Published with bot.combat.rules
-- before the Infernal Arena hunt.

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
        -- The inverted window just ended; top up now if hurt, while the
        -- next Contrarium is still seconds away.
        local hp = engine.player.hp or 0
        local hp_max = engine.player.hp_max or 0
        if hp_max > 0 and hp < hp_max * 0.85 then
            drink()
        end
    end
    was_contrarium = contrarium_up
    return contrarium_up
end

return {
    reactions = {
        {
            text = "inverts your healing",
            action = function()
                bot.combat.hold(4000)
            end,
        },
    },
    blockers = {
        {
            when = poll,
        },
    },
}
