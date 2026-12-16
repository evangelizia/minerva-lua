--- name: Seavoice
--- keywords: boss, seavoice, vigil, voice in the sea

-- Voice in the Sea: Call of the Sea charges a hit that curses anyone without
-- Vigil. Every account stocks and slots Vigil first, then uses it from the
-- potion slot on the charge message.

local IS_MAIN = bot.isMain()

local M = {}

local function main()
    bot.combat.rules("Voice in the Sea", "rules.seavoice")
    local ready, err = bot.party.prepare("Vigil", "party.vigil", { timeout = 60000 })
    if not ready then
        error("Vigil preparation failed: " .. tostring(err))
    end

    bot.travel("seavoice", "r2", "Left")
    bot.checkpoint()

    engine.waitUntil(function() return bot.monster("Voice in the Sea") ~= nil end, 15000)
    print("seavoice", bot.kill("Voice in the Sea", { timeout = 600000 }))
end

M.main = main

if IS_MAIN then
    main()
end

return M
