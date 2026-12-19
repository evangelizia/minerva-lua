-- Na'al: Quake deals 20% of max HP true damage every 2 seconds, and
-- the Veni/Vidi cycle (every 15 seconds) drops 200%-of-max-HP DoTs a
-- few seconds apart. No healing inversion here, so the slotted potion
-- goes in whenever HP falls under 40% (Veni leaves far less than that
-- when survived), at full intake. The 60 second potion cooldown keeps
-- most attempts honest. Published with bot.combat.rules before the
-- Infernal Arena hunt. Void Highlord is the documented solo class for
-- this fight; these rules only time the potion.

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
        engine.log("naal: " .. name .. " used the potion slot")
    elseif result ~= "cooldown" then
        engine.log("naal: " .. name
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
