--- name: Escherion
--- desc: Kills Escherion, breaking the Staff of Inversion first.
--- keywords: boss, escherion, staff

-- Escherion: he is invulnerable while the Staff of Inversion stands, so the
-- staff is a blocker that dies first.

bot.travel("escherion", "Boss")
print("at", engine.player.map, engine.player.cell)

engine.waitUntil(function() return bot.monster("Escherion") ~= nil end, 15000)
local result = bot.kill("Escherion", {
    timeout = 600000,
    blockers = { "Staff of Inversion" },
})
print("escherion", result)
