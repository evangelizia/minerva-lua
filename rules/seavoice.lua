-- Voice in the Sea: Call of the Sea announces the charge with "You will not
-- resist!" and Voice of the Sea lands 5 seconds later. Vigil lasts 6 seconds,
-- so use it from the potion slot on the message and pause casting briefly.

return {
    reactions = {
        {
            text = "You will not resist!",
            action = function()
                if not engine.player.auras["Vigil"] then
                    local deadline = engine.now() + 4000
                    while engine.now() < deadline do
                        local result = bot.combat.potion("Vigil")
                        if result ~= "wait" then break end
                        engine.wait(100)
                    end
                end
                bot.combat.hold(1500)
            end,
        },
    },
}
