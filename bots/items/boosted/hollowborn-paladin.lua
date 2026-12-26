--- name: Hollowborn Paladin
--- keywords: hollowborn paladin, hbp, armor, let's get you a suit, lae's hardcore contract, sparrow's blood, brilliant aura, condensed mana, human soul

-- Hollowborn Paladin armor acquire, ported from
-- Hollowborn/HollowbornPaladin (LetsGetYouASuit /
-- CoreHollowbornPaladin.HBPaladin) in refs/skua-scripts: quest
-- 7557 ("Let's Get You a Suit") pays the armor. Cross-checked
-- against the wiki (tools/aqw-wiki: Hollowborn Paladin, reward
-- of Let's Get You a Suit). The armor is not a class (the wiki
-- tags it armor and lists no class skills or rank for it), so
-- there is no rank-up step.
--
-- The 7557 turn-in chain is reused from the Radiant Goddess of
-- War script (bots/items/boosted/radiant-goddess-of-war), the
-- same way the Hollowborn DoomKnight script reuses its contract
-- and Shadow of Fate legs: Lae's Hardcore Contract (7556: Soul
-- Potion, 50 Human Souls, 13 Fallen Souls), Sparrow's Blood
-- (the Arcangrove daily, bots/dailies/sparrows-blood),
-- Brilliant Aura (BLoD), Dark Arts Scholar (DoomWood rank 3,
-- shop 277), Gem of Superiority off Legion Fenrir, Exalted
-- Paladin Seal (Good rank 10, shop 1308, 500k gold), Condensed
-- Mana off Unending Avatar, and 200 Human Souls. Level 75 first
-- (bots/farm/leveling), as in Skua. Skua's EquipClass swaps are
-- not ported, as in the other ports; fights use the
-- equipped class. The post-summoning cosmetics (quests
-- 7558-7560) are not included: the Radiant Goddess chain covers
-- the Helmet and Classic armor when those are needed.
--
-- M.getHollowbornPaladin() is exported for scripts that need
-- the armor.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "HollowbornPaladin"
local ARMOR = "Hollowborn Paladin"
local LEVEL = 75

local Leveling = require("bots.farm.leveling")
local Radiant = require("bots.items.boosted.radiant-goddess-of-war")

local function owns(item)
    return bot.inventory.owns(item)
end

function M.getHollowbornPaladin()
    if owns(ARMOR) then
        print(LABEL .. ": already owned")
        return true
    end

    if (bot.player.level or 0) < LEVEL then
        if not Leveling.main(LEVEL) then
            return false, "level " .. LEVEL .. " not reached"
        end
    end

    local ok, err = Radiant.ensureHollowbornPaladin()
    if not ok then return false, err end
    if not owns(ARMOR) then
        return false, "Hollowborn Paladin did not arrive after quest 7557"
    end
    print(LABEL .. ": acquired")
    return true
end

M.acquire = M.getHollowbornPaladin
M.getHBP = M.getHollowbornPaladin

function M.main()
    local ok, err = M.getHollowbornPaladin()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
