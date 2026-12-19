-- Key of Sholemoh: Laser Beam deals 1,000 true damage every 2.5
-- seconds, and every 18 seconds Hyper Beam Charge warns "Prepare for
-- your undoing!" then lands 3,000 true damage 4 seconds later. True
-- damage ignores defense, so the fight is attrition: top up on the
-- charge warning so the beam lands on a fuller pool, and sip the
-- slotted potion whenever HP falls under 35% between beams (the
-- 60 second cooldown keeps most attempts honest). Published with
-- bot.combat.rules before the Infernal Arena hunt.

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
        engine.log("key-of-sholemoh: " .. name .. " used the potion slot")
    elseif result ~= "cooldown" then
        engine.log("key-of-sholemoh: " .. name
            .. " could not use the potion slot: " .. tostring(result))
    end
end

local function hurt(fraction)
    local hp = engine.player.hp or 0
    local hp_max = engine.player.hp_max or 0
    return hp_max > 0 and hp < hp_max * fraction
end

local function poll()
    if hurt(0.35) then
        drink()
    end
    return false
end

return {
    reactions = {
        {
            text = "Prepare for your undoing!",
            action = function()
                if hurt(0.75) then
                    drink()
                end
            end,
        },
    },
    blockers = {
        {
            when = poll,
        },
    },
}
