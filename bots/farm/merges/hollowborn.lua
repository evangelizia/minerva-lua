--- name: Hollowborn Merge
--- keywords: hollowborn, merge, hollowborn challenge, hbchallenge, executioner, hollowborn druid, hollowborn spirit, hollowborn spite, l'dia, shadow rider
--- select[Item]: Hollowborn Executioner, Hollowborn Druid, Hollowborn Executioner's Bite, Hollowborn Executioner's Bite + Axe, Dual Hollowborn Cleavers, Hollowborn Executioner's Hood, Hollowborn Gas Mask, Hollowborn Gas Mask + Locks, Hollowborn Scarves, Hollowborn Druid Gauntlet, Hollowborn Druid Spikes, Hollowborn Druid Spike, Hollowborn Druid Staff, Hollowborn Druid Rune Gate, Hollowborn Druid's Antlered Skull, Hollowborn Druid's Hooded Visage, Hollowborn Druid's Hood, Hollowborn Druid's Runed Cape, Hollowborn Druid's Cape, Hollowborn Druid's Runes, Hollowborn Druid's Burning Cape, Hollowborn Druid's Burning Aura
--- input[Quantity]: number, 1

-- Hollowborn merge shop (1887 in hbchallenge), L'dia's shop. Costs come
-- from the shop row at runtime through lib.merge, gold price included.
-- Taught costs: Hollowborn Spirit and Spite through Double Crossed
-- (7549), since every turn-in pays both, so farming one to its target
-- covers the other up to the same count; the Shadow Rider drops (Adept,
-- Locks, Shag, Blades, Cleaver, Executioner's Axe) hunted in hbchallenge;
-- and the Druidic Soothsayer pieces bought from Maedoc's shop (689 in
-- dragonrune), which gate on Druid Grove rank 5 to 10 by piece, farmed
-- first when the wanted row needs one. Executioner's Bite is this shop's
-- own row, merged first for Bite + Axe. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local DruidGroveRep = require("bots.rep.druid-grove")

local TRAINER_NEED = {
    { item = '"Trainer" Defeated', qty = 1, map = "hbchallenge", monster = "Shadow Rider" },
}

local function riderDrop(name)
    return { item = name, kind = "hunt", map = "hbchallenge", monster = "Shadow Rider" }
end

local function druidicBuy(id, name)
    return { item = name, kind = "buy", shopId = 689, map = "dragonrune", id = id }
end

-- Druid Grove rank Maedoc's shop asks for the piece under each Hollowborn
-- Druid row.
local DRUIDIC_RANK = {
    ["Hollowborn Druid"] = 9,
    ["Hollowborn Druid Rune Gate"] = 10,
    ["Hollowborn Druid Gauntlet"] = 8,
    ["Hollowborn Druid Spikes"] = 8,
    ["Hollowborn Druid Spike"] = 8,
    ["Hollowborn Druid Staff"] = 8,
    ["Hollowborn Druid's Burning Aura"] = 7,
    ["Hollowborn Druid's Burning Cape"] = 7,
    ["Hollowborn Druid's Runes"] = 7,
    ["Hollowborn Druid's Cape"] = 6,
    ["Hollowborn Druid's Runed Cape"] = 6,
    ["Hollowborn Druid's Antlered Skull"] = 5,
    ["Hollowborn Druid's Hooded Visage"] = 5,
    ["Hollowborn Druid's Hood"] = 5,
}

local function prerequisites(item)
    local rank = DRUIDIC_RANK[item]
    if not rank then return true end
    if bot.faction("Druid Grove").rank >= rank then return true end
    local ok, err = pcall(function() return DruidGroveRep.main(rank) end)
    if not ok or err == false then
        print("Hollowborn Merge: Druid Grove rank " .. rank .. " not reached: "
            .. tostring(err))
        return false
    end
    return bot.faction("Druid Grove").rank >= rank
end

local M = require("lib.merge").create({
    label = "Hollowborn Merge",
    shop = 1887,
    map = "hbchallenge",
    defaultItem = "Hollowborn Executioner",
    prerequisites = prerequisites,
    ingredients = {
        [54932] = { item = "Hollowborn Spirit", kind = "quest", quest = 7549,
            registerDrops = "all", needs = TRAINER_NEED },
        [54933] = { item = "Hollowborn Spite", kind = "quest", quest = 7549,
            registerDrops = "all", needs = TRAINER_NEED },
        [54656] = riderDrop("Hollowborn Adept"),
        [54658] = riderDrop("Hollowborn Locks"),
        [54659] = riderDrop("Hollowborn Shag"),
        [54662] = riderDrop("Hollowborn Blades"),
        [54666] = riderDrop("Hollowborn Executioner's Axe"),
        [54667] = riderDrop("Hollowborn Cleaver"),
        [54664] = { item = "Hollowborn Executioner's Bite", kind = "merge", id = 54664 },
        [77181] = druidicBuy(77181, "Druidic Soothsayer"),
        [77182] = druidicBuy(77182, "Druidic Soothsayer's Antlered Skull"),
        [77183] = druidicBuy(77183, "Druidic Soothsayer's Hooded Visage"),
        [77184] = druidicBuy(77184, "Druidic Soothsayer Hood"),
        [77185] = druidicBuy(77185, "Druidic Soothsayer's Runed Cape"),
        [77186] = druidicBuy(77186, "Druidic Soothsayer's Cape"),
        [77187] = druidicBuy(77187, "Druidic Soothsayer's Runes"),
        [77188] = druidicBuy(77188, "Druidic Soothsayer's Burning Cape"),
        [77189] = druidicBuy(77189, "Druidic Soothsayer's Burning Aura"),
        [77190] = druidicBuy(77190, "Druidic Soothsayer Rune Gate"),
        [77191] = druidicBuy(77191, "Druidic Soothsayer Staff"),
        [77192] = druidicBuy(77192, "Druidic Soothsayer Spike"),
        [77193] = druidicBuy(77193, "Druidic Soothsayer Spikes"),
        [77194] = druidicBuy(77194, "Druidic Soothsayer Gauntlet"),
    },
})

if IS_MAIN then
    M.main()
end

return M
