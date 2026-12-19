--- name: Burning Blade Of Abezeth
--- keywords: burning blade of abezeth, bboa, blade, weapon, item, lightcaster, celestial champion, celestial arena, champion sash, aranx

-- Burning Blade Of Abezeth, ported from
-- Other/Weapons/BurningBladeOfAbezeth.cs: the Celestial Arena
-- quests first (bots/story/queen-of-monsters/11-celestial-arena),
-- then merge the blade from the Celestial Champion shop (1474 in
-- celestialarena) through lib.merge. Merge costs cross-checked
-- against the wiki: Champion Sash x20 (hunted off Aranx in
-- celestialarenad r10, Pad Left) and Gold Voucher 500k x3 (bought
-- with held gold). Skua's solo class swap for the sash hunt and
-- its Lucky enhance after buying are not ported, as in the other
-- item ports: fights use the equipped class, so bring a
-- solo-capable class, and enhance the blade in game if wanted.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local CelestialArena = require("bots.story.queen-of-monsters.11-celestial-arena")

local BLADE = "Burning Blade Of Abezeth"

local Merge = require("lib.merge").create({
    label = "BurningBladeOfAbezeth",
    shop = 1474,
    map = "celestialarena",
    defaultItem = BLADE,
    ingredients = {
        ["Champion Sash"] = {
            kind = "hunt",
            map = "celestialarenad",
            cell = "r10",
            pad = "Left",
            monster = "Aranx",
        },
        ["Gold Voucher 500k"] = {
            kind = "voucher",
            id = 61043,
            size = "500k",
        },
    },
})

function M.main()
    if bot.inventory.owns(BLADE) then
        print("BurningBladeOfAbezeth: already owned")
        return true
    end
    CelestialArena.main()
    local ok = Merge.main(BLADE)
    if not ok then
        print("BurningBladeOfAbezeth: not acquired")
        return false
    end
    if not bot.inventory.owns(BLADE) then
        if not Shared.waitFor(BLADE, 1, { timeout = 5000 }) then
            print("BurningBladeOfAbezeth: the blade did not arrive after buying it")
            return false
        end
    end
    print("BurningBladeOfAbezeth: acquired")
    return true
end

M.getBBoA = M.main

if IS_MAIN then
    M.main()
end

return M
