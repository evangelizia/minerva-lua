--- name: Dead Lines Merge
--- keywords: deadlines, dead lines, merge, timestream ravager, unbound thread, shadows of war
--- select[Item]: Timestream Ravager, Timestream Ravager's Visor, Timestream Ravager's Hat, Timestream Ravager's Morph, Timestream Ravager's Morph + Hat, Timestream Ravager's Symbol, Timestream Ravager's Cutlass, Timestream Ravager's Cutlasses, Timestream Ravager's Dark Hook, Timestream Ravager's Dark Hooks, Timestream Ravager's Pistol, Timestream Ravager's Pistols, Enchanted ShadowFlame Portal
--- input[Quantity]: number, 1

-- Dead Lines merge shop (2169 in deadlines), a port of
-- ShadowsOfWar/MergeShops/DeadLinesMerge.cs. Costs come from
-- the shop row at runtime through lib.merge. Taught costs:
-- Unbound Thread through Fallen Branches (8869, lib/sow-mats)
-- and Gold Voucher 100k bought with held gold. Runs the Shadows
-- of War story through Dead Lines (chapter 19) first, the way
-- Skua's Unbound Thread farm gates on DeadLines(). Fights use
-- the equipped class.

local IS_MAIN = bot.isMain()

local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")
local Mats = require("lib.sow-mats")

local function prerequisites()
    local ok, err = pcall(function() return SoWStory.through(19) end)
    if not ok then
        print("DeadLinesMerge: Shadows of War story through Dead Lines "
            .. "did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "DeadLinesMerge",
    shop = 2169,
    map = "deadlines",
    defaultItem = "Timestream Ravager",
    prerequisites = prerequisites,
    ingredients = {
        ["Unbound Thread"] = Mats.unboundThread,
        ["Gold Voucher 100k"] = { kind = "voucher", id = 62749, size = "100k" },
    },
})

if IS_MAIN then
    M.main()
end

return M
