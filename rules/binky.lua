-- Binky (DoomVault, level 50, 4-star): the wiki lists a plain Ram
-- attack and a long skill list; two of those skills decide the
-- fight, and the poll below holds attacks while either is up:
--
-- - Counter Attack cuts incoming damage to zero and reflects every
--   hit back, so attacking into it only hurts the attacker (the
--   eclipse-ascension Masakado shape).
-- - Noxious Decay prevents HoTs and turns heals into damage, so
--   rotation heals must not fire inside the window; the rules API
--   cannot mute single skills, so the whole rotation holds, and
--   the slotted potion goes in on the falling edge, when healing
--   intake is whole again (the cervus-malus shape).
--
-- The wiki gives no duration or cooldown for either aura, so the
-- hold keys off aura presence instead of a timed reaction.
-- Mind Twist (a regenerating shield until broken) needs the
-- opposite: keep hitting so the shield breaks before the regen
-- wins. Skill Locked (last skill locked 45 s), his immunity to
-- stun, and his player stuns need no answer here: the rotation
-- runner already skips unavailable skills and tries the next rule.
-- Published with bot.combat.rules before every Binky hunt.

local was_noxious = false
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
        engine.log("binky: " .. name .. " used the potion slot")
    elseif result ~= "cooldown" then
        engine.log("binky: " .. name
            .. " could not use the potion slot: " .. tostring(result))
    end
end

local function poll()
    local auras = engine.player.auras or {}
    local noxious_up = auras["Noxious Decay"] ~= nil
    if was_noxious and not noxious_up then
        -- The inverted window just ended; top up now if hurt, while
        -- the next Noxious Decay is still seconds away.
        local hp = engine.player.hp or 0
        local hp_max = engine.player.hp_max or 0
        if hp_max > 0 and hp < hp_max * 0.85 then
            drink()
        end
    end
    was_noxious = noxious_up
    local counter_up = bot.target ~= nil
        and bot.target:aura("Counter Attack") ~= nil
    return counter_up or noxious_up
end

return {
    blockers = {
        {
            when = poll,
            party = true,
        },
    },
}
