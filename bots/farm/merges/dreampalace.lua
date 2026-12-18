--- name: Dreampalace Merge
--- keywords: dreampalace, dream palace, merge, strong axe of golmoth, golmoth, zahad
--- select[Item]: Strong Axe of Golmoth, Vibrant Axe of Golmoth, Awakened Axe of Golmoth, Strong Scythe of Gazeroth, Vibrant Scythe of Gazeroth, Awakened Scythe of Gazeroth, Strong Bow of Zelkur, Vibrant Bow of Zelkur, Awakened Bow of Zelkur, Strong Scimitar of Zal, Vibrant Scimitar of Zal, Awakened Scimitar of Zal, Djinn Realm TechSuit, Polycrystalline Tactical Helm, Solarcore Battering Shield, Polycrystalline Silicon Helm, Polycrystalline Silicon Visor, Back-Up Solarcore Shield, Amplified Djinn Realm TechGuard, Djinn Realm TechGuard
--- input[Quantity]: number, 1

-- Dreampalace merge shop (1961 in dreampalace), a port of
-- Other/MergeShops/DreampalaceMerge.cs. Costs come from
-- the shop row at runtime through lib.merge; the Strong/
-- Vibrant/Awakened chains merge through this shop's own
-- rows from the boss drops. Runs the Dream Palace story
-- first, as Skua does.

local IS_MAIN = bot.isMain()

local DreamPalace = require("bots.story.dreampalace")

local function prerequisites(item)
    local ok, err = pcall(function() return DreamPalace.main() end)
    if not ok then
        print("DreampalaceMerge: Dream Palace story did not complete: "
            .. tostring(err))
        return false
    end
    return true
end

local function hunt(monster)
    return { map = "dreampalace", monster = monster }
end

local M = require("lib.merge").create({
    label = "Dreampalace Merge",
    shop = 1961,
    map = "dreampalace",
    defaultItem = "Strong Axe of Golmoth",
    prerequisites = prerequisites,
    ingredients = {
        ["Axe of Golmoth"] = hunt("Golmoth"),
        ["Scales of Golmoth"] = hunt("Golmoth"),
        ["Token of Water"] = hunt("Mote of Mana"),
        ["Token of Fire"] = hunt("Mote of Power"),
        ["Token of Earth"] = hunt("Mote of Earth"),
        ["Token of Air"] = hunt("Mote of Air"),
        ["Zahad's Ancient Gem"] = hunt("Zahad"),
        ["Scythe of Gazeroth"] = hunt("Gazeroth"),
        ["Souls of Gazeroth"] = hunt("Gazeroth"),
        ["Claws of Zelkur"] = hunt("Zelkur"),
        ["Bow of Zelkur"] = hunt("Zelkur"),
        ["Feathers of Zal"] = hunt("Zal"),
        ["Scimitar of Zal"] = hunt("Zal"),
    },
})

if IS_MAIN then
    M.main()
end

return M
