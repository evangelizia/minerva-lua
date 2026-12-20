--- name: Temple Delve Merge
--- keywords: temple delve merge, templedelve merge, void nation caster, nation ritualist, doomed extract, nation caster
--- select[Item]: Nation Ritualist Visage, Nation Ritualist Morph + Locks, Horned Void Nation Ritualist Visage, Nation Ritualist Void Gate, Nation Ritualist Gateway, Nation Ritualist Orb Pet, Nation Ritualist Rune, Nation Ritualist's Sigil, Nation Ritualist's Dual Swirling Sigils, Void Nation Ritualist Spear, Void Nation Caster, Nation Caster, Scholar of Nulgath, Scholar of Nulgath Hair, Scholar of Nulgath Ponytail, Scholar of Nulgath Scarf, Prof Polish
--- input[Quantity]: number, 1

-- Temple Delve merge shop (2232 in templedelve), ported from
-- Seasonal/StaffBirthdays/Nulgath/TempleDelveMerge.cs. Costs
-- come from the shop row at runtime through lib.merge; the
-- Temple Delve story (bots/story/temple-delve) runs first, the
-- way Skua runs its Storyline before the merge. Doomed Extract
-- turns in quest 9090; Nation Ritualist pieces drop off Doomed
-- Fiend, and the gem/diamond costs ride Supplies.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local TempleDelveStory = require("bots.story.temple-delve.00-temple-delve")

local storyDone = false
local function prerequisites()
    if storyDone then return true end
    local called, result = pcall(function() return TempleDelveStory.main() end)
    storyDone = called and result ~= false
    if not storyDone then
        print("TempleDelveMerge: Temple Delve story did not complete: "
            .. tostring(result))
    end
    return storyDone
end

local function nationFarm(boss)
    return function(item, quant)
        if bot.inventory.count(item) >= quant then return true end
        local ok, err = Supplies.ensureMaterial(item, quant, boss or "Escherion")
        if not ok then return false, err end
        return true
    end
end

local mats = nationFarm()

local Merge = require("lib.merge").create({
    label = "Temple Delve Merge",
    shop = 2232,
    map = "templedelve",
    defaultItem = "Void Nation Caster",
    prerequisites = prerequisites,
    ingredients = {
        ["Doomed Extract"] = { kind = "quest", quest = 9090,
            needs = {
                { map = "templedelve", monster = "Delirious Elemental",
                    item = "Elemental Study", qty = 6 },
                { map = "templedelve", monster = "Infested Nation",
                    item = "Infestation Study", qty = 6 },
                { map = "templedelve", monster = "Doomed Fiend",
                    item = "Fiend Worm", qty = 1 },
            } },
        ["Tainted Gem"] = { kind = "farm", farm = mats },
        ["Dark Crystal Shard"] = { kind = "farm", farm = mats },
        ["Diamond of Nulgath"] = { kind = "farm", farm = mats },
        ["Nation Ritualist"] = { kind = "hunt", map = "templedelve",
            monster = "Doomed Fiend" },
        ["Void Nation Ritualist"] = { kind = "hunt", map = "templedelve",
            monster = "Doomed Fiend" },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
