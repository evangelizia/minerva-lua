--- name: Twilight Zone Merge
--- keywords: twilight zone, twilightzone, merge, evacuation protocol suit, undine visitor badge, sundered tentacle, leviathan scale, belly-up
--- select[Item]: Evacuation Protocol Suit, Emergency Scuba Hood, Evacuation Drill Hair + Beard, Evacuation Drill Locks, Sea Base Flotation Device, Sea Base Emergency Hose, Sea Base Flotation Ring, Sea Base Flotation Rings, Mindflayer's Infested Bow and Arrow, Devouring Sea's Blade, Devouring Sea's Blades, Eldritch Twilight Dirk, Eldritch Twilight Daggers
--- input[Quantity]: number, 1

-- Twilight Zone merge shop (2293 in twilightzone), a port of
-- Other/MergeShops/TwilightZoneMerge.cs. Costs come from the shop row at
-- runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Undine Visitor Badges off Astravian Illusion, Sundered
-- Tentacles through Belly-Up (9269), and Leviathan Scales off Leviathan.
-- A cost the script has not been taught stops the buy instead of guessing.
-- Runs the Twilight Zone story first, like Skua. Fights with the equipped
-- class.

local IS_MAIN = bot.isMain()

local TwilightZone = require("bots.story.age-of-ruin.04-twilight-zone")

local function prerequisites()
    local ok, err = pcall(function() return TwilightZone.main() end)
    if not ok then
        print("Twilight Zone Merge: Twilight Zone story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "Twilight Zone Merge",
    shop = 2293,
    map = "twilightzone",
    defaultItem = "Evacuation Protocol Suit",
    prerequisites = prerequisites,
    ingredients = {
        ["Undine Visitor Badge"] = { kind = "hunt", map = "sunlightzone",
            monster = "Astravian Illusion" },
        [78132] = { item = "Sundered Tentacle", kind = "quest", quest = 9269,
            lockedHint = "complete the Twilight Zone story first", needs = {
            { item = "Leviathan Tentacle", qty = 1, map = "twilightzone", monster = "Leviathan" },
            { item = "Decay Essence", qty = 8, map = "twilightzone", monster = "Decay Spirit" },
            { item = "Tarnished Icicle", qty = 8, map = "twilightzone", monster = "Ice Guardian" },
        } },
        ["Leviathan Scale"] = { kind = "hunt", map = "twilightzone", monster = "Leviathan" },
    },
})

if IS_MAIN then
    M.main()
end

return M
