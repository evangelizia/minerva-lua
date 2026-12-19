-- Azalith's Scythe: Eviscerate hits every second and Decapitate deals
-- 70% of the target's current HP every 10 seconds, true damage with no
-- warning and no healing inversion. The fight is attrition, so the
-- blocker poll below sips the slotted potion whenever HP falls under
-- 40% (Decapitate leaves 30%, so the sip lands right after it). The
-- 60 second potion cooldown keeps most attempts honest. Published
-- with bot.combat.rules before the Infernal Arena hunt.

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
        engine.log("azaliths-scythe: " .. name .. " used the potion slot")
    elseif result ~= "cooldown" then
        engine.log("azaliths-scythe: " .. name
            .. " could not use the potion slot: " .. tostring(result))
    end
end

local function poll()
    local hp = engine.player.hp or 0
    local hp_max = engine.player.hp_max or 0
    if hp_max > 0 and hp < hp_max * 0.4 then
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
