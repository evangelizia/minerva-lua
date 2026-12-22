--- name: Super Slayin Merge
--- keywords: super slayin, merge, superslayin, martial artist, ryoku, enchanted martial artist
--- select[Item]: Enchanted Martial Artist's Gi, Enchanted Ryoku's Spikes, Enchanted Master's Gi, Enchanted Super Ryoku Morph, Enchanted Super Ryoku Spikes, Squoglin Pet, Bulbamoglin Pet, Charmoglin Pet
--- input[Quantity]: number, 1

-- Super Slayin merge shop (2321 in superslayin), a port of
-- Other/MergeShops/SuperSlayinMerge.cs. Costs come from
-- the shop row at runtime through lib.merge; the Gi chain
-- (Martial Artist's -> Master's -> Enchanted) merges
-- through this shop's own rows.

local IS_MAIN = bot.isMain()

local M = require("lib.merge").create({
    label = "Super Slayin Merge",
    shop = 2321,
    map = "superslayin",
    defaultItem = "Enchanted Martial Artist's Gi",
    ingredients = {
        ["Martial Artist's Gi"] = { map = "dragonkoi",
            monster = "Ryoku" },
        ["Ryoku's Spikes"] = { map = "dragonkoi", monster = "Ryoku" },
        ["Fatal Lily"] = { map = "superslayin",
            monster = "Newb Cybot" },
        ["Pockey Ball"] = { map = "superslayin", monster = "Charidon" },
        ["Dragon Orb"] = { map = "superslayin",
            monster = "Super Ryoku" },
        ["Master's Gi"] = { map = "superslayin",
            monster = "Super Ryoku" },
        ["Super Ryoku Morph"] = { map = "superslayin",
            monster = "Super Ryoku" },
        ["Super Ryoku Spikes"] = { map = "superslayin",
            monster = "Super Ryoku" },
    },
})

if IS_MAIN then
    M.main()
end

return M
