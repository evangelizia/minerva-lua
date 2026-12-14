--- name: SpellCrafting REP
--- keywords: spellcrafting, spell crafting, rep, reputation, rank

-- SpellCrafting rank farm, a port of CoreFarms.SpellCraftingREP's upper half:
-- quest 2322 "Crafted: Scrolls of Plague Flare" wants one Hallow Ink, which the
-- Dragonrune Hall shop 549 sells, so a round buys a batch of fifty and turns
-- the quest in fifty times before shopping again.
--
-- Skua farms quest 2299 with Ember Ink below rank 4 first. Both quests are open
-- from the start, so this uses only the higher one; add 2299 as an earlier
-- phase if the server ever refuses 2322 at low reputation. Skua also gathers
-- Mystic Quills and Mystic Parchment for the spellbook merge, which is not part
-- of the reputation loop, and its one-time quest 2260 is likewise left out.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local INK_SHOP = 549
local INK_MAP = "dragonrune"
local HALLOW_INK = 13285
local BATCH = 50

local PHASES = {
    { map = INK_MAP, quests = {
        { id = 2322, items = {},
          buy = { shop = INK_SHOP, map = INK_MAP, item = HALLOW_INK, qty = BATCH },
          times = BATCH },
    } },
}

function M.main(rank)
    return Rep.farm({
        name = "SpellCrafting REP",
        faction = "SpellCrafting",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
