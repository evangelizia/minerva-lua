--- name: SpellCrafting REP
--- keywords: spellcrafting, spell crafting, rep, reputation, rank

-- SpellCrafting rank farm, a port of CoreFarms.SpellCraftingREP. Shop 549 in
-- Dragonrune Hall is a merge shop: one merge gives five ink for one Mystic
-- material, so a round of fifty ink needs ten of the material hunted first.
-- Below rank 4 that is Mystic Quills from Slugfit in Mobius for Ember Ink
-- (quest 2299); from rank 4 on, Mystic Parchment from the Skull Warrior in
-- the Underworld for Hallow Ink (quest 2322). At rank 0 the one-time quest
-- 2260 runs first, the way Skua does it.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")

local M = {}

local INK_SHOP = 549
local INK_MAP = "dragonrune"
local EMBER_INK = 13280
local HALLOW_INK = 13285
local BATCH = 50
local BATCH_MATERIAL = 10

local UNLOCK = {
    { id = 2260, map = "castleundead",
      collect = { map = "dragonrune", items = {
          { send = 1920, item = 18872, qty = 1 },
      } },
      items = { { "Arcane Parchment", 13, "Skeletal Warrior" } } },
}

local PHASES = {
    { map = INK_MAP, quests = {
        { id = 2299,
          items = { { "Mystic Quills", BATCH_MATERIAL, "Slugfit", "mobius" } },
          buy = { shop = INK_SHOP, map = INK_MAP, item = EMBER_INK, qty = BATCH },
          times = BATCH },
    } },
    { map = INK_MAP, minRank = 4, quests = {
        { id = 2322,
          items = { { "Mystic Parchment", BATCH_MATERIAL, "Skull Warrior", "underworld" } },
          buy = { shop = INK_SHOP, map = INK_MAP, item = HALLOW_INK, qty = BATCH },
          times = BATCH },
    } },
}

function M.main(rank)
    if bot.faction("SpellCrafting").rank == 0 then
        Rep.chain("SpellCrafting REP", UNLOCK)
    end
    local ok = Rep.farm({
        name = "SpellCrafting REP",
        faction = "SpellCrafting",
        rank = rank,
        phases = PHASES,
    })
    if ok then
        for _, ink in ipairs({ "Ember Ink", "Hallow Ink" }) do
            local leftover = bot.inventory.count(ink)
            if leftover > 0 then
                pcall(bot.inventory.sell, ink, leftover)
            end
        end
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
