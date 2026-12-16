--- name: Escherion
--- keywords: boss, escherion, staff
--- input[Kills]: number, 999999

-- Escherion: he is invulnerable while the Staff of Inversion stands, so the
-- staff is a blocker that dies first. The rules live in rules/escherion.lua
-- and are published to the party, so every account fighting Escherion answers
-- the same mechanics. A death is a pause: the checkpoint brings the account
-- back to the boss cell and the fight goes on.

local IS_MAIN = bot.isMain()

local M = {}

local function main()
    bot.combat.rules("Escherion", "rules.escherion")
    local kills = math.floor(MINERVA.inputs["Kills"] or 999999)

    bot.travel("escherion", "Boss")
    bot.checkpoint()

    for count = 1, kills do
        engine.waitUntil(function() return bot.monster("Escherion") ~= nil end, 15000)
        local result = bot.kill("Escherion", { timeout = 600000 })
        print("escherion", count, result)
        if result ~= "killed" then
            error("Escherion: fight ended: " .. tostring(result), 0)
        end
    end
end

M.main = main

if IS_MAIN then
    main()
end

return M
