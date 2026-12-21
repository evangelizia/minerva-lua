--- name: Moonlight Khopesh Merge
--- keywords: moonlight khopesh, khopesh, merge, mogloween, celestial khopesh, khonsu seal, lunar, stellar
--- select[Item]: Moonlit Khopesh, Great Moonlit Khopesh, Lunar Khopesh, Stellar Khopesh, Celestial Khopesh
--- input[Quantity]: number, 1

-- Moonlight Khopesh merge shop (1175), a port of
-- Seasonal/Mogloween/MoonlightKhopeshMerge.cs. Costs come
-- from the shop row at runtime through lib.merge; the
-- chain (Moonlit -> Great -> Lunar -> Stellar -> Celestial)
-- merges through this shop's own rows. Skua passes the
-- current map as the shop map; the wiki locates the shop
-- at the Khopesh of Dreams in the Book of Lore -- a toolbar
-- menu, not a joinable map (there is no /join bookoflore),
-- so the current map is passed here too and the menu shop
-- opens from wherever the player stands. Runs the
-- Crux Ship storyline first, as Skua does.

local IS_MAIN = bot.isMain()

local CruxShip = require("bots.story.cruxship")

local function prerequisites(item)
    local ok, err = pcall(function() return CruxShip.main() end)
    if not ok then
        print("MoonlightKhopeshMerge: Crux Ship story did not complete: "
            .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "Moonlight Khopesh Merge",
    shop = 1175,
    map = bot.player.map or "battleon",
    defaultItem = "Celestial Khopesh",
    prerequisites = prerequisites,
    ingredients = {
        ["Khonsu Seal"] = { map = "cruxship", monster = "Apephryx" },
    },
})

if IS_MAIN then
    M.main()
end

return M
