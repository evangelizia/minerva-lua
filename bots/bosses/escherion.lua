--- name: Escherion
--- keywords: boss, escherion, staff

-- Escherion: he is invulnerable while the Staff of Inversion stands, so the
-- staff is a blocker that dies first. The rules live in rules/escherion.lua
-- and are published to the party, so every account fighting Escherion answers
-- the same mechanics.

bot.combat.rules("Escherion", "rules.escherion")

bot.travel("escherion", "Boss")
print("at", engine.player.map, engine.player.cell)

engine.waitUntil(function() return bot.monster("Escherion") ~= nil end, 15000)
local result = bot.kill("Escherion", { timeout = 600000 })
print("escherion", result)
