--- name: Smoke test
--- desc: Prints what the engine sees, then kills one monster in the current cell.
--- keywords: smoke, combat, test

-- Smoke test for the combat slice: run it in the game and read the console.
-- It prints what the engine sees, then kills one monster in the current cell.

print("mode", engine.player.mode, "map", engine.player.map, "cell", engine.player.cell)
print("player", engine.player.name, "hp", engine.player.hp, "target", engine.player.target)

local name = "Slime" -- change to a monster in the current cell
local monster = bot.monster(name)
if not monster then
    print("no", name, "in this cell")
    return
end
print("found", monster.name, "m" .. monster.id, "hp", monster.hp .. "/" .. monster.hp_max,
    "cell", monster.cell)

-- Blockers are killed first: bot.kill("Boss", { blockers = { "Companion" } })
local result = bot.kill(monster, { timeout = 60000, tick = 200 })
print("kill", result, "hp", engine.player.hp, "target", engine.player.target)
