-- Cold Thunder: the skies rumble before the storm hits. Drink
-- Bananach's Last Will from the potion slot on the warning and hold
-- attacks until it lands.

local POTION = "Bananach's Last Will"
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
        engine.log("cold-thunder: " .. tostring(engine.player.name) .. " used " .. POTION)
    elseif result ~= last_result then
        engine.log("cold-thunder: " .. tostring(engine.player.name)
            .. " could not use " .. POTION .. ": " .. tostring(result))
    end
    last_result = result
end

return {
    reactions = {
        {
            text = "The skies rumble. Prepare yourself!",
            action = function()
                drink()
                bot.combat.hold(1500)
            end,
        },
    },
}
