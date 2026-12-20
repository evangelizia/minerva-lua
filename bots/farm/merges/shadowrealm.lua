--- name: Shadowrealm Merge
--- keywords: shadowrealm, shadow realm, merge, hollowborn reaper, hollowborn battlemage, hollowborn ranger, hollow soul, kasebel, lae
--- select[Item]: Hollowborn Chained Reaper, Hollowborn Chained Guard, Hollowborn Fiend Reaper, Hollowborn Fiend Guard, Hollowborn DragonSlayer, Hollowborn Vine Rogue, Hollowborn Thorn Assassin, Hollowborn Ranger, Hollowborn Battlemage, Hollowborn Thunderlord, Hollowborn Vampire, Hollowborn Reaper's Kama, Enchanted Hollowborn Bow, Hollowborn Ranger Bow, Hollowborn Ranger Quiver, Hollowborn Battlemage Rune, Hollowborn Reaper's Minion, Hollowborn Reaper's Sheathed Katana, Hollowborn DragonSlayer's Scarf, Hollowborn DragonSlayer's Cape, Hollowborn Wreath of Thorns, Hollowborn Thorn Guardian, Hollowborn Vampire Flying Skulls, Hollowborn Thunderlord Lightning Cape, Hollowborn Reaper's Daggers, Hollowborn Reaper's Kamas, Hollowborn Battlemage Hammers, Hollowborn Battlemage Armaments, Hollowborn Daggers of Thorns, Hollowborn Thunderlord Lightnings, Hollowborn Poison Claws, Hollowborn Ranger's Hat + Locks, Hollowborn Ranger's Hat, Hollowborn Battlemage Hood, Hollowborn Battlemage Hood + Locks, Hollowborn DragonSlayer's Helm, Hollowborn DragonSlayer's Beard, Hollowborn Assassin's Locks, Hollowborn Assassin's Locks + Scarf, Hollowborn Assassin's Hair, Hollowborn Assassin's Hair + Scarf, Hollowborn Fiend Hair, Blind Hollowborn Fiend Hair, Hollowborn Fiend Mask, Hollowborn Reaper's Hood, Hollowborn Reaper's Hood + Locks, Hollowborn Reaper's Hooded Mask, Hollowborn Fiend Reaper's Horns, Hollowborn Reaper's Ponytail, Blind Hollowborn Reaper's Ponytail, Hollowborn Reaper's Mask + Ponytail, Hollowborn Vampire Hair, Hollowborn Vampire Mask, Hollowborn Thunderlord Visor, Hollowborn Thunderlord Visage, Hollowborn Battlemage Hammer, Hollowborn Thunderlord Lightning, Hollowborn Battlemage Sigil, Hollowborn Reaper's Scythe, Hollowborn Vampire Scythe, Hollowborn Reaper's Katana, Hollowborn Blade of Thorns, Hollowborn DragonSlayer's Blade, Hollowborn Whip of Agony
--- input[Quantity]: number, 1

-- Shadowrealm Merge shop (1889 in shadowrealm). Costs come from the shop
-- row at runtime through lib.merge. Taught costs: Bone Dust in
-- battleunderb, Hollow Souls off Hollowborn Tamers in hbchallenge, Gold
-- Voucher 25k bought with held gold, Death's Oversight and Death's Scythe
-- off Death in shadowattack, Unmoulded Fiend Essence bought in
-- tercessuinotlim, the Yulgar Undine pieces through that shop's own
-- merge script, the Dawn Fortress pieces through its merge script (its
-- Recruit and General drops are hunted here directly), and this shop's
-- own Reaper pieces merged first for the Scythe. Rows gated on Hollowborn
-- rank farm that rep first. A cost the script has not been taught stops
-- the buy instead of guessing. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local HollowbornRep = require("bots.rep.hollowborn")
local Undine = require("bots.farm.merges.yulgar-undine")
local DawnFortress = require("bots.farm.merges.dawn-fortress")

local function deathDrop(name)
    return { item = name, kind = "hunt", map = "shadowattack", cell = "Boss",
        pad = "Left", monster = "Death" }
end

local function undinePiece(name, id)
    return { item = name, kind = "merge", id = id, shop = Undine }
end

local function dawnPiece(name, id)
    return { item = name, kind = "merge", id = id, shop = DawnFortress }
end

local INGREDIENTS = {
    [598] = { item = "Bone Dust", kind = "hunt", map = "battleunderb",
        cell = "Enter", pad = "Spawn" },
    [55159] = { item = "Hollow Soul", kind = "hunt", map = "hbchallenge",
        monster = "Hollowborn Tamer" },
    [57304] = { item = "Gold Voucher 25k", kind = "voucher", size = "25k" },
    [61825] = deathDrop("Death's Oversight"),
    [25117] = deathDrop("Death's Scythe"),
    [57447] = { item = "Unmoulded Fiend Essence", kind = "buy", shopId = 1951,
        map = "tercessuinotlim", id = 57447 },
    [78540] = { item = "Gilded Scout's Quiver", kind = "hunt", map = "neofortress",
        monster = "Vindicator Recruit" },
    [78542] = { item = "Vindicator Scout's Bow", kind = "hunt", map = "neofortress",
        monster = "Vindicator Recruit" },
    [78551] = { item = "Blessed Rune of Vindication", kind = "hunt", map = "neofortress",
        monster = "Vindicator General" },
    [78559] = { item = "Battlegear of Vindication", kind = "hunt", map = "neofortress",
        monster = "Vindicator General" },
    [78285] = undinePiece("Poisonous Rogue", 78285),
    [78286] = undinePiece("Nightshade Thorn Assasasin", 78286),
    [78287] = undinePiece("Elven Assassin's Locks", 78287),
    [78288] = undinePiece("Elven Assassin's Locks + Scarf", 78288),
    [78289] = undinePiece("Elven Assassin's Hair", 78289),
    [78290] = undinePiece("Elven Assassin's Scarf", 78290),
    [78291] = undinePiece("Poisonous Thorn Wreath", 78291),
    [78292] = undinePiece("Nightshade Assassin Guardian", 78292),
    [78293] = undinePiece("Reversed Blade of Thorns", 78293),
    [78294] = undinePiece("Reversed Daggers of Thorns", 78294),
    [78295] = undinePiece("Envenomed Whip of Agony", 78295),
    [78296] = undinePiece("Envenomed Gauntlet", 78296),
    [78532] = dawnPiece("Dawn Vindicator Archer", 78532),
    [78545] = dawnPiece("Dawn Vindicator General", 78545),
    [78541] = dawnPiece("Bright Bow of the Dawn", 78541),
    [78547] = dawnPiece("Vindicator General's Hood", 78547),
    [78548] = dawnPiece("Vindicator General's Hood + Locks", 78548),
    [78534] = dawnPiece("Vindicator Archer's Hat + Locks", 78534),
    [78536] = dawnPiece("Vindicator Archer's Hat", 78536),
    [78554] = dawnPiece("Blessed Hammer of the Dawn", 78554),
    [78555] = dawnPiece("Blessed Hammers of the Dawn", 78555),
    [78552] = dawnPiece("Blessed Shield of Vindication", 78552),
}

-- Reaper pieces this shop itself merges, bought first for the Scythe.
for name, id in pairs({
    ["Hollowborn Reaper's Daggers"] = 61782,
    ["Hollowborn Reaper's Kamas"] = 61783,
    ["Hollowborn Reaper's Kama"] = 61784,
    ["Hollowborn Reaper's Minion"] = 61785,
}) do
    INGREDIENTS[name] = { kind = "merge", id = id }
end

-- Hollowborn rank the shop asks for, by row.
local RANK = {
    ["Hollowborn Thunderlord Lightning"] = 2,
    ["Hollowborn Thunderlord Lightnings"] = 2,
    ["Hollowborn Thunderlord Visage"] = 3,
    ["Hollowborn Thunderlord Visor"] = 3,
    ["Hollowborn Vampire Hair"] = 3,
    ["Hollowborn Vampire Mask"] = 3,
    ["Hollowborn Thunderlord Lightning Cape"] = 4,
    ["Hollowborn Vampire Flying Skulls"] = 4,
    ["Hollowborn Vampire Scythe"] = 5,
    ["Hollowborn Assassin's Hair"] = 5,
    ["Hollowborn Assassin's Hair + Scarf"] = 5,
    ["Hollowborn Assassin's Locks"] = 5,
    ["Hollowborn Assassin's Locks + Scarf"] = 5,
    ["Hollowborn Wreath of Thorns"] = 5,
    ["Hollowborn Blade of Thorns"] = 6,
    ["Hollowborn Daggers of Thorns"] = 6,
    ["Hollowborn Poison Claws"] = 6,
    ["Hollowborn Whip of Agony"] = 6,
    ["Hollowborn Thunderlord"] = 6,
    ["Hollowborn Vampire"] = 6,
    ["Hollowborn Vine Rogue"] = 7,
    ["Hollowborn Thorn Assassin"] = 7,
    ["Hollowborn DragonSlayer"] = 8,
    ["Hollowborn DragonSlayer's Blade"] = 8,
    ["Hollowborn DragonSlayer's Helm"] = 8,
    ["Hollowborn DragonSlayer's Beard"] = 8,
    ["Hollowborn DragonSlayer's Cape"] = 8,
    ["Hollowborn DragonSlayer's Scarf"] = 8,
    ["Hollowborn Chained Reaper"] = 9,
    ["Hollowborn Chained Guard"] = 9,
    ["Hollowborn Fiend Reaper"] = 9,
    ["Hollowborn Fiend Guard"] = 9,
    ["Hollowborn Reaper's Kama"] = 9,
    ["Hollowborn Reaper's Daggers"] = 9,
    ["Hollowborn Reaper's Kamas"] = 9,
    ["Hollowborn Reaper's Scythe"] = 9,
    ["Hollowborn Reaper's Katana"] = 9,
    ["Hollowborn Reaper's Minion"] = 9,
    ["Hollowborn Reaper's Sheathed Katana"] = 9,
    ["Hollowborn Thorn Guardian"] = 9,
    ["Hollowborn Fiend Hair"] = 9,
    ["Blind Hollowborn Fiend Hair"] = 9,
    ["Hollowborn Fiend Mask"] = 9,
    ["Hollowborn Reaper's Hood"] = 9,
    ["Hollowborn Reaper's Hood + Locks"] = 9,
    ["Hollowborn Reaper's Hooded Mask"] = 9,
    ["Hollowborn Fiend Reaper's Horns"] = 9,
    ["Hollowborn Reaper's Ponytail"] = 9,
    ["Blind Hollowborn Reaper's Ponytail"] = 9,
    ["Hollowborn Reaper's Mask + Ponytail"] = 9,
}

local function prerequisites(item)
    local rank = RANK[item]
    if not rank then return true end
    if bot.faction("Hollowborn").rank >= rank then return true end
    local ok, err = pcall(function() return HollowbornRep.main(rank) end)
    if not ok or err == false then
        print("Shadowrealm Merge: Hollowborn rank " .. rank .. " not reached: "
            .. tostring(err))
        return false
    end
    return bot.faction("Hollowborn").rank >= rank
end

local M = require("lib.merge").create({
    label = "Shadowrealm Merge",
    shop = 1889,
    map = "shadowrealm",
    defaultItem = "Hollowborn Battlemage",
    prerequisites = prerequisites,
    ingredients = INGREDIENTS,
})

if IS_MAIN then
    M.main()
end

return M
