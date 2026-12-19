--- name: Kathool's Chest Merge
--- keywords: kathool's chest, kathools chest, merge, kathooldepths, adeptus kathooli, remnant of the deep, sacrosanct tendril, mindsmasher, domination spear
--- select[Item]: Adeptus Kathooli, Adeptus Kathooli Morph, Adeptus Kathooli Visage, Sacrosanct Tendril Morph, Sacrosanct Tendril Visage, Adeptus Kathooli Hood, Adeptus Kathooli Fins, Barbarous MindSmasher, Barbarous MindSmashers, Apex MindSmasher Blade, Apex MindSmasher Blades, Leviathan Domination Spear, Leviathan Domination Spears, Thyllian Domination Spear, Thyllian Domination Spears
--- input[Quantity]: number, 1

-- Kathool's Chest merge shop (2322 in kathooldepths), a port of
-- Other/MergeShops/KathoolsChestMerge.cs. Costs come from the
-- shop row at runtime through lib.merge. Taught costs: the eight
-- Kathool Adept prerequisite armors through their own merges and
-- Kathool Acolyte off Kathool in deepchaos. Remnant of the Deep
-- (and the other ultra-boss costs on the non-Adeptus rows) are
-- not farmed here, as in Skua: the spec stops the buy and says
-- to prefarm them yourself (God of the Depths is an ultra boss).

local IS_MAIN = bot.isMain()

local Abyssal = require("bots.farm.merges.abyssal-zone")
local Midnight = require("bots.farm.merges.midnight-zone")
local SeaVoiceMerge = require("bots.farm.merges.seavoice-merge")
local Seaview = require("bots.farm.merges.seaview-souvenirs")
local Trench = require("bots.farm.merges.trench-observe")
local Twilight = require("bots.farm.merges.twilight-zone")
local Undine = require("bots.farm.merges.undine-commissary")

local function remnantPrefarm(item, quant)
    if bot.inventory.count(item) >= quant then return true end
    print("KathoolsChestMerge: need " .. quant .. " " .. item
        .. " (holding " .. bot.inventory.count(item) .. "); it is an"
        .. " ultra-boss drop, prefarm it yourself, then rerun")
    return false
end

local M = require("lib.merge").create({
    label = "KathoolsChestMerge",
    shop = 2322,
    map = "kathooldepths",
    defaultItem = "Adeptus Kathooli",
    ingredients = {
        ["Ashray Villager"] = { kind = "merge", shop = Seaview },
        ["Undine Defence Director"] = { kind = "merge", shop = Undine },
        ["Evacuation Protocol Suit"] = { kind = "merge", shop = Twilight },
        ["Ashray Elf Warden"] = { kind = "merge", shop = Abyssal },
        ["DeepWater Drow"] = { kind = "merge", shop = Trench },
        ["Midnight Glaucus Sage"] = { kind = "merge", shop = SeaVoiceMerge },
        ["Elven Heritage Guardian"] = { kind = "merge", shop = Midnight },
        ["Kathool Acolyte"] = { kind = "hunt", map = "deepchaos",
            monster = "Kathool" },
        ["Remnant of the Deep"] = { kind = "farm", farm = remnantPrefarm },
    },
})

if IS_MAIN then
    M.main()
end

return M
