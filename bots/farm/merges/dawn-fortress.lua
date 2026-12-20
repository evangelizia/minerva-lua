--- name: Dawn Fortress Merge
--- keywords: dawn fortress, dawn vindicators fortress, neofortress, merge, dawn vindicator general, dawn vindicator archer, bright bow of the dawn, blessed shield of vindication, grace orb
--- select[Item]: Dawn Vindicator Archer, Vindicator Scout, Dawn Vindicator General, Vindicator Captain, Hollowborn Ranger, Hollowborn Battlemage, Enchanted Hollowborn Bow, Hollowborn Ranger Bow, Bright Bow of the Dawn, Hollowborn Battlemage Rune, Hollowborn Ranger Quiver, Hollowborn Battlemage Hammers, Hollowborn Battlemage Armaments, Blessed Hammers of the Dawn, Blessed Battlegear of the Dawn, Hollowborn Ranger's Hat + Locks, Hollowborn Ranger's Hat, Vindicator General's Hood, Vindicator General's Hood + Locks, Vindicator Captain's Hood, Vindicator Captain's Hood + Locks, Vindicator Archer's Hat + Locks, Vindicator Archer's Hat, Vindicator Scout's Hat + Locks, Vindicator Scout's Hat, Hollowborn Battlemage Hood, Hollowborn Battlemage Hood + Locks, Hollowborn Battlemage Hammer, Blessed Hammer of the Dawn, Blessed Shield of Vindication, Hollowborn Battlemage Sigil
--- input[Quantity]: number, 1

-- Dawn Fortress Merge shop (2300 in neofortress). Costs come from the
-- shop row at runtime through lib.merge. Taught costs: Bone Dust in
-- battleunderb, Hollow Souls off Hollowborn Tamers in hbchallenge, Gold
-- Voucher 25k bought with held gold, Grace Orbs through Grace Extraction
-- (9291, or 10297 for members; the legend version pays two orbs), and
-- the Vindicator drops in neofortress: Badges, Quivers, Scout Bows and
-- Grace Extracted off Recruits, Soldier Hair off Soldiers, and the
-- blessed pieces off the Vindicator General. This shop's own pieces are
-- merged first when a row turns one in. A cost the script has not been
-- taught stops the buy instead of guessing. Runs the Neo Fortress story
-- first, since Grace Extraction (9291) opens at the end of its chain.
-- Fights with the equipped class.

local IS_MAIN = bot.isMain()

local NeoFortress = require("bots.story.hollowborn.02-neo-fortress")

local function prerequisites()
    local ok, err = pcall(function() return NeoFortress.main() end)
    if not ok then
        print("Dawn Fortress Merge: Neo Fortress story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local function recruitDrop(name)
    return { item = name, kind = "hunt", map = "neofortress", monster = "Vindicator Recruit" }
end

local function generalDrop(name)
    return { item = name, kind = "hunt", map = "neofortress", monster = "Vindicator General" }
end

local INGREDIENTS = {
    [598] = { item = "Bone Dust", kind = "hunt", map = "battleunderb",
        cell = "Enter", pad = "Spawn" },
    [55159] = { item = "Hollow Soul", kind = "hunt", map = "hbchallenge",
        monster = "Hollowborn Tamer" },
    [57304] = { item = "Gold Voucher 25k", kind = "voucher", size = "25k" },
    [78531] = { item = "Grace Orb", kind = "quest", member = 10297, nonMember = 9291,
        lockedHint = "complete the Neo Fortress story first",
        registerDrops = "all", needs = {
        { item = "Grace Extracted", qty = 20, map = "neofortress", monster = "Vindicator Recruit" },
    } },
    [63978] = { item = "Vindicator Badge", kind = "hunt", map = "neofortress",
        monster = "Vindicator Recruit" },
    [78537] = { item = "Vindicator Soldier's Hair", kind = "hunt", map = "neofortress",
        monster = "Vindicator Soldier" },
    [78540] = recruitDrop("Gilded Scout's Quiver"),
    [78542] = recruitDrop("Vindicator Scout's Bow"),
    [78551] = generalDrop("Blessed Rune of Vindication"),
    [78553] = generalDrop("Blessed Sigil of Vindication"),
    [78557] = generalDrop("Hammer of Vindication"),
    [78558] = generalDrop("Hammers of Vindication"),
    [78559] = generalDrop("Battlegear of Vindication"),
}

-- Pieces this shop itself merges, bought first when a row turns one in.
for name, id in pairs({
    ["Vindicator Scout"] = 78533, ["Vindicator Captain"] = 78546,
    ["Vindicator Captain's Hood"] = 78549,
    ["Vindicator Captain's Hood + Locks"] = 78550,
    ["Vindicator Scout's Hat"] = 78539,
    ["Vindicator Scout's Hat + Locks"] = 78538,
    ["Blessed Hammers of the Dawn"] = 78555,
}) do
    INGREDIENTS[name] = { kind = "merge", id = id }
end

local M = require("lib.merge").create({
    label = "Dawn Fortress Merge",
    shop = 2300,
    map = "neofortress",
    defaultItem = "Hollowborn Battlemage",
    prerequisites = prerequisites,
    ingredients = INGREDIENTS,
})

if IS_MAIN then
    M.main()
end

return M
