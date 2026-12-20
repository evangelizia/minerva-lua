--- name: Hidden Duat Merge
--- keywords: hidden duat, hiddenduat, merge, apophis medjai, umbral bow of aaru, umbral scythe of aaru, dark medjai cape, crown of chaos, zhoom
--- select[Item]: Apophis Medjai, Umbral Bow of Aaru, Umbral Scythe of Aaru, Dark Medjai Cape, Apophis Medjai Helm, Apophis Medjai Hair, Apophis Medjai Locks, Apophis Medjai Bangs, Apophis Medjai Morph, Apophis Medjai Visage, Apophis Medjai Bangs Visage, Apophis Medjai Horned Morph, Apophis Medjai Horned Visage
--- input[Quantity]: number, 1

-- Hidden Duat merge shop (2501 in hiddenduat). Costs come from the shop
-- row at runtime through lib.merge. Taught costs: Crown of Chaos through
-- Whims of Man and Beast (9965), which needs Duanmutef Glyphs off Anubian
-- Overseers, Neith's Uraeus off Pharaoh Neith, and Apophis' Violet Favor
-- off Umbral Chaos, and Gold Voucher 100k bought with held gold. The helm
-- pieces this shop itself merges are bought first when a row turns one
-- in. Runs the Hidden Duat story first, since 9965 opens off Dragon of
-- Duat (9964) and the boss cells sit behind that chain. Fights with the
-- equipped class.

local IS_MAIN = bot.isMain()

local HiddenDuatStory = require("bots.story.shadow-of-doom.05-hidden-duat")

local INGREDIENTS = {
    [89495] = { item = "Crown of Chaos", kind = "quest", quest = 9965,
        lockedHint = "complete the Hidden Duat story first",
        registerDrops = "all", needs = {
        { item = "Duanmutef Glyph", qty = 6, map = "hiddenduat", monster = "Anubian Overseer" },
        { item = "Neith's Uraeus", qty = 1, map = "hiddenduat", monster = "Pharaoh Neith" },
        { item = "Apophis' Violet Favor", qty = 1, map = "hiddenduat", monster = "Umbral Chaos" },
    } },
    ["Gold Voucher 100k"] = { kind = "voucher", id = 62749, size = "100k" },
}

-- Pieces this shop itself merges, bought first when a row turns one in.
for name, id in pairs({
    ["Apophis Medjai Hair"] = 88091, ["Apophis Medjai Locks"] = 88092,
    ["Apophis Medjai Bangs"] = 88093, ["Apophis Medjai Morph"] = 88094,
    ["Apophis Medjai Visage"] = 88095,
    ["Apophis Medjai Bangs Visage"] = 88096,
    ["Apophis Medjai Horned Morph"] = 88097,
    ["Apophis Medjai Horned Visage"] = 88098,
    ["Apophis Medjai Helm"] = 88099,
}) do
    INGREDIENTS[name] = { kind = "merge", id = id }
end

local function prerequisites()
    local ok, err = pcall(function() return HiddenDuatStory.main() end)
    if not ok then
        print("Hidden Duat Merge: Hidden Duat story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local M = require("lib.merge").create({
    label = "Hidden Duat Merge",
    shop = 2501,
    map = "hiddenduat",
    defaultItem = "Apophis Medjai",
    prerequisites = prerequisites,
    ingredients = INGREDIENTS,
})

if IS_MAIN then
    M.main()
end

return M
