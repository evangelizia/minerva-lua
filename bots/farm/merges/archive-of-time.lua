--- name: Archive of Time Merge
--- keywords: archive of time, merge, cathedral, divine guardian of aegis, aegis, time key, data scroll
--- select[Item]: Aegis Guardian, Savior Of Aegis, Divine Guardian Of Aegis, Divine Guardian's Scythe, Divine Guardian Wings
--- input[Quantity]: number, 1

-- Archive of Time merge shop (1347 in cathedral), a port
-- of Seasonal/NewYear/ArchiveofTimeMerge.cs. Costs come
-- from the shop row at runtime through lib.merge.

local IS_MAIN = bot.isMain()

local M = require("lib.merge").create({
    label = "Archive of Time Merge",
    shop = 1347,
    map = "cathedral",
    defaultItem = "Divine Guardian Of Aegis",
    ingredients = {
        ["Aegis Armor"] = { map = "cathedral",
            monster = "Skeletal Warrior" },
        ["Aegis Robe"] = { map = "cathedral",
            monster = "Infernal Knight" },
        ["Aegis Ward"] = { map = "cathedral",
            monster = "Pactagonal Knight" },
        ["Blessed Metal"] = { map = "cathedral",
            monster = "Corrupted Sentry" },
        ["Golden Faceplate"] = { map = "cathedral",
            monster = "Flying Pieball" },
        ["Data Scroll"] = { map = "cathedral",
            monster = "Data Glitch" },
        ["Time Key"] = { map = "cathedral",
            monster = "Incarnation of Time" },
    },
})

if IS_MAIN then
    M.main()
end

return M
