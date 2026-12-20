--- name: Exaltia Merge
--- keywords: exaltia, merge, timeinn, exalted apotheosis, exalted penultima, exalted unity, apostate, thaumaturgus, insignia, exalted node
--- select[Item]: Exalted Apotheosis, Dual Exalted Apotheosis, Exalted Penultima, Exalted Unity, Exalted Duality, Apostate Ultima, Thaumaturgus Ultima, Apostate Omega, Thaumaturgus Omega, Apostate Alpha, Thaumaturgus Alpha, Celestial Magia, Riftwalker, Ascendant, Cryptic, Cryptic Runes, Cryptic Daggers, Riftwalker Anchored Portal, Riftwalker Contemplative Portals, Riftwalker Density Blade, Riftwalker Sentinel Blade, Riftwalker Spectral Blade, Riftwalker Horns, Riftwalker Horned Locks, Riftwalker Battle Guard, Ascendant Dagger Zodiac, Ascendant Hammer Zodiac, Ascendant Scythe Zodiac, Ascendant Staff Zodiac, Ascendant Tome Zodiac, Ascendant Wand Zodiac, Ascendant Grand Zodiac, Ascendant Enlightened Vision, Ascendant Enlightened Locks, Exalted Drone Battlepet
--- input[Quantity]: number, 1

-- Exaltia Merge shop (2010 in timeinn), a port of
-- Other/MergeShops/ExaltiaMerge.cs. Costs come from the shop
-- row at runtime through lib.merge (verified live against
-- shop 2010): the Alpha weapons turn in Exalted Nodes,
-- Artillery Shards, Relic Pieces and Forgemetal, each higher
-- tier consumes the pair below it, and from Omega up every
-- tier also turns in Ultra insignias. Nested same-shop rows
-- recurse through the merge runner.
--
-- Taught costs: Exalted Node off the r3 elementals (any
-- monster in the cell), Exalted Artillery Shard off The
-- Engineer, Exalted Relic Piece off The Warden, and Exalted
-- Forgemetal off Ezrajal, all in timeinn. The insignias
-- (Ezrajal, Warden, Engineer) are daily Ultra quest rewards
-- (one a day each) with no farm here: held copies count,
-- shortfalls stop the buy and say the Ultra daily is the
-- manual step, the way Skua logs them. Exalted Drone Pet
-- is likewise not taught. Fights use the equipped class.

local IS_MAIN = bot.isMain()

local M = {}

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function insigniaFarm(item, quant)
    if owned(item) >= quant then return true end
    print("Exaltia Merge: " .. item .. " " .. owned(item) .. "/" .. quant
        .. " held; the rest comes from the daily Ultra quest (one a day)")
    return false
end

local Merge = require("lib.merge").create({
    label = "Exaltia Merge",
    shop = 2010,
    map = "timeinn",
    defaultItem = "Exalted Apotheosis",
    ingredients = {
        [62024] = { item = "Exalted Node", kind = "hunt", map = "timeinn",
            cell = "r3", pad = "Bottom" },
        [62021] = { item = "Exalted Artillery Shard", kind = "hunt",
            map = "timeinn", monster = "The Engineer" },
        [62022] = { item = "Exalted Relic Piece", kind = "hunt",
            map = "timeinn", monster = "The Warden" },
        [62023] = { item = "Exalted Forgemetal", kind = "hunt",
            map = "timeinn", monster = "Ezrajal" },
        [61915] = { item = "Ezrajal Insignia", kind = "farm",
            farm = insigniaFarm },
        [61916] = { item = "Warden Insignia", kind = "farm",
            farm = insigniaFarm },
        [61917] = { item = "Engineer Insignia", kind = "farm",
            farm = insigniaFarm },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
