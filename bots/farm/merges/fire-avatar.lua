--- name: Fire Avatar Merge
--- keywords: fire avatar, fireavatar, merge, avatar tyndarius, tyndarius, infernal flame pyromancer, fire avatar's favor, favor
--- input[Item]: string, Infernal Flame Pyromancer
--- input[Quantity]: number, 1

-- Fire Avatar merge shop (2038 in fireavatar). There is no merge script for
-- this shop in the Skua scripts, only its ingredient farm
-- (Other/FireAvatarFavorFarm.cs), so the shop's contents are not listed
-- here: the item is a text input, its cost is read from the shop row at
-- runtime through lib.merge, and the one cost the script has been taught is
-- Fire Avatar's Favor, farmed through Avatar's Rage (8244). A different
-- cost stops the buy instead of guessing. Quest 8244 sits at the end of the
-- Tyndarius chain (slot 412), so the story has to be unlocked first. Fights
-- with the equipped class.

local IS_MAIN = bot.isMain()

local FAVOR_ID = 62876

local M = require("lib.merge").create({
    label = "Fire Avatar Merge",
    shop = 2038,
    map = "fireavatar",
    defaultItem = "Infernal Flame Pyromancer",
    ingredients = {
        [FAVOR_ID] = { item = "Fire Avatar's Favor", kind = "quest", quest = 8244,
            lockedHint = "complete the Tyndarius story first",
            registerDrops = "item", needs = {
            { item = "Onslaught Defeated", qty = 6, map = "fireavatar", cell = "r4", pad = "Right" },
            { item = "Elemental Defeated", qty = 6, map = "fireavatar", cell = "r6", pad = "Left" },
        } },
    },
})

function M.farmFavor(quant)
    return M.farmIngredient(FAVOR_ID, quant or 300)
end

if IS_MAIN then
    M.main()
end

return M
