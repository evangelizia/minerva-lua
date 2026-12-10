--- name: Escherion
--- keywords: boss, escherion, staff

-- Escherion: he is invulnerable while the Staff of Inversion stands, so the
-- staff is a blocker that dies first. The rules live in rules/escherion.lua
-- and are published to the party, so every account fighting Escherion answers
-- the same mechanics. A death is a pause: the checkpoint brings the account
-- back to the boss cell and the fight goes on.

local IS_MAIN = bot.isMain()

local M = {}

local function main()
    bot.combat.rules("Escherion", "rules.escherion")

    bot.travel("escherion", "Boss")
    bot.checkpoint()

    engine.waitUntil(function() return bot.monster("Escherion") ~= nil end, 15000)
    print("escherion", bot.kill("Escherion", { timeout = 600000 }))
end

M.main = main

if IS_MAIN then
    main()
end

return M
