-- Voice in the Sea: Call of the Sea announces the charge with "You will not
-- resist!" and Voice of the Sea lands 5 seconds later. Vigil lasts 6 seconds,
-- so use it from the potion slot on the message and pause casting briefly.

return {
    reactions = {
        {
            text = "You will not resist!",
            action = function()
                local name = tostring(engine.player.name)
                if engine.player.auras["Vigil"] then
                    engine.log("seavoice: " .. name .. " already has Vigil")
                else
                    engine.log("seavoice: " .. name .. " is using Vigil")
                    local deadline = engine.now() + 4000
                    local result
                    while engine.now() < deadline do
                        local ok, value = pcall(bot.combat.potion, "Vigil")
                        if not ok then
                            result = tostring(value)
                            break
                        end
                        result = value
                        if result ~= "wait" then break end
                        engine.wait(100)
                    end
                    if result ~= "sent" then
                        engine.log("seavoice: " .. name .. " could not use Vigil: " .. tostring(result))
                    end
                end
                bot.combat.hold(1500)
            end,
        },
    },
}
