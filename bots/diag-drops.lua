--- name: Diag Drops
--- keywords: diag, debug, monster drops, vampire

-- Temporary diagnostic: why does Twisted Paw's Head not surface in
-- bot.monsterDrops.where() inside safiria? Remove after use.

bot.travel("safiria")

local q = bot.quest(522)
print("diag known", q.ensureKnown())
print("diag unlocked", q.isUnlocked(), "status", q.status())
print("diag accept", q.accept())
print("diag status after accept", q.status(), "name", q.data() and q.data().name)

local placements = 0
local twisted_cell = nil
for id, row in pairs(engine.placements()) do
    placements = placements + 1
    if row.name and row.name:lower():find("twisted", 1, true) then
        print("diag placement", id, row.mon_id, row.name, row.cell)
        twisted_cell = row.cell
    end
end
print("diag placements", placements)

-- Drop tables only fill for monsters in the player's own cell, so stand in
-- Twisted Paw's cell before scanning.
if twisted_cell then
    bot.travel("safiria", twisted_cell)
end

local scan = bot.monsterDrops.scan()
print("diag scan total", scan.total, "answered", scan.answered,
    "unknown", #scan.unknown, "complete", scan.complete, "aborted", scan.aborted)
print("diag unknown ids", table.concat(scan.unknown, ","))

for mon_id, list in pairs(engine.monsterDrops()) do
    for _, drop in ipairs(list) do
        if drop.name:lower():find("twisted paw", 1, true) then
            print("diag drop type", mon_id, "item", drop.item_id, "name", drop.name)
            print("diag drop req_quests", table.concat(drop.req_quests, ","))
            print("diag drop quest_gated", table.concat(drop.quest_gated, "|"))
        end
    end
end

local spot = bot.monsterDrops.where("Twisted Paw's Head")
print("diag where cell", spot.cell, "complete", spot.complete,
    "monsters", #spot.monsters, "cells", #spot.cells)

local gated = bot.monsterDrops.where("Twisted Paw's Head", { gated = true })
print("diag where gated cell", gated.cell, "complete", gated.complete,
    "monsters", #gated.monsters)
