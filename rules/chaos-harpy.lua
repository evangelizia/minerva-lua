-- Chaos Harpy: Shriek Charge warns before Shriek lands, cutting damage
-- resistance unless Shriekward is up. Drink on the warning, and fall back to
-- the debuff itself if the warning is missed.

local POTION = "Shriekward Potion"
local last_attempt = 0
local last_result

local function drink()
    local now = engine.now()
    if now - last_attempt < 1500 then return end
    last_attempt = now
    local result
    local deadline = now + 4000
    while true do
        local ok, value = pcall(bot.combat.potion, POTION)
        result = ok and value or ("error: " .. tostring(value))
        if result ~= "wait" or engine.now() >= deadline then break end
        engine.wait(100)
    end
    if result == "sent" then
        engine.log("chaos-harpy: " .. tostring(engine.player.name) .. " used " .. POTION)
    elseif result ~= last_result then
        engine.log("chaos-harpy: " .. tostring(engine.player.name)
            .. " could not use " .. POTION .. ": " .. tostring(result))
    end
    last_result = result
end

return {
    reactions = {
        {
            text = "WATCH OUT! The Chaos Harpy is about to Shriek!",
            action = function()
                drink()
                bot.combat.hold(1500)
            end,
        },
    },
    blockers = {
        {
            when = function()
                if engine.player.auras["Shriek"] then drink() end
                return false
            end,
        },
    },
}
