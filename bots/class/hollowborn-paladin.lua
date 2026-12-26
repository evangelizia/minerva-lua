--- name: Hollowborn Paladin Class
--- keywords: hollowborn paladin, hbp, class, let's get you a suit, lae's hardcore contract, sparrow's blood, brilliant aura, condensed mana, human soul
--- select[Rank up to 10]: Yes, No

-- Hollowborn Paladin class acquire, ported from
-- Hollowborn/HollowbornPaladin (LetsGetYouASuit /
-- CoreHollowbornPaladin.HBPaladin) in refs/skua-scripts: quest
-- 7557 ("Let's Get You a Suit") pays the class. Cross-checked
-- against the wiki (tools/aqw-wiki: Hollowborn Paladin, reward
-- of Let's Get You a Suit).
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
-- not ported, as in the other class ports; fights use the
-- equipped class. The post-summoning cosmetics (quests
-- 7558-7560) are not included: the Radiant Goddess chain covers
-- the Helmet and Classic armor when those are needed.
--
-- M.getHollowbornPaladin(opts) is exported for scripts that need
-- the class; opts.rankUp (default true) ranks it to 10 after
-- acquiring and also ranks an owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "HollowbornPaladin"
local CLASS = "Hollowborn Paladin"
local LEVEL = 75

local Leveling = require("bots.farm.leveling")
local RankUp = require("bots.farm.rank-up-class")
local Radiant = require("bots.items.boosted.radiant-goddess-of-war")

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owns(item)
    return bot.inventory.owns(item)
end

function M.getHollowbornPaladin(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owns(CLASS) then
        print(LABEL .. ": already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
            return false, "Hollowborn Paladin owned but rank 10 not reached"
        end
        return true
    end

    if (bot.player.level or 0) < LEVEL then
        if not Leveling.main(LEVEL) then
            return false, "level " .. LEVEL .. " not reached"
        end
    end

    local ok, err = Radiant.ensureHollowbornPaladin()
    if not ok then return false, err end
    if not owns(CLASS) then
        return false, "Hollowborn Paladin did not arrive after quest 7557"
    end
    print(LABEL .. ": acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
        return false, "Hollowborn Paladin acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getHollowbornPaladin
M.getHBP = M.getHollowbornPaladin

function M.main()
    local ok, err = M.getHollowbornPaladin({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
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
