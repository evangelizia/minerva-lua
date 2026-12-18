--- name: Goose Merge
--- keywords: goose, merge, goose, queen's sage, queen's sage scythe, cysero's cookie
--- select[Item]: Queen's Sage, Queen's Sage Hood, Queen's Sage Cape, Queen's Sage Scythe, GIANT Mountain of Socks, Cyser-Duck Painting, Bucket of Paint Helm, Sock Ape, Chris P. Bacon, Grandhonk Goose the Gray
--- input[Quantity]: number, 1

-- Goose merge shop (58 in goose), a port of
-- Other/MergeShops/GooseMerge.cs. Costs come from the shop
-- row at runtime through lib.merge.

local IS_MAIN = bot.isMain()

local M = require("lib.merge").create({
    label = "Goose Merge",
    shop = 58,
    map = "goose",
    defaultItem = "Queen's Sage Scythe",
    ingredients = {
        ["Cysero's Cookie"] = { map = "goose", monster = "Queen's Sage" },
    },
})

if IS_MAIN then
    M.main()
end

return M
