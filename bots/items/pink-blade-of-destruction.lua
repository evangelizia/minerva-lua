--- name: Pink Blade of Destruction
--- keywords: pink blade of destruction, pbod, blade, weapon, item, forging a friendship, fuchsia dye, zealous badge

-- Pink Blade of Destruction, ported from
-- Other/Weapons/PinkBladeofDestruction.cs: Doomwood Part 3 first
-- (bots/story/doomwood/doomwood-part-3), then Forging a Friendship (7650) --
-- 50 Fuchsia Dye farmed on Pink-a-licious Prowl (1487, 10 a turn-in),
-- the mine-crafting unlock (lib/minecrafting) plus 500 Spirit Orbs
-- on the 2082/2083 turn-ins (Skua's SoulSearching boss loop is not
-- ported), 5 Zealous Badges on A Solemn Favor (7616), and
-- the Unicorn Essence and Gem Power hunts in undergroundlabb. The
-- wiki's Fuchsia Dye and Zealous Badge pages confirm both loop
-- rewards and their use in Forging a Friendship; quantities come
-- from the quest definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local DoomwoodPart3 = require("bots.story.doomwood.doomwood-part-3")
local MineCrafting = require("lib.minecrafting")
local Shared = require("lib.shared")

local BLADE = "Pink Blade of Destruction"
local BLADE_QUEST = 7650
local DYE = "Fuchsia Dye"
local DYE_QTY = 50
local BADGE = "Zealous Badge"
local BADGE_QTY = 5
local SPIRIT_ORB = "Spirit Orb"
local SPIRIT_ORB_QTY = 500

-- CoreBLOD.UnlockMineCrafting (lib/minecrafting) plus the 500 orbs
-- Forging a Friendship eats.
local function ensureMineCrafting()
    if Shared.chainCompleted(bot.quest(2084))
        and bot.inventory.count(SPIRIT_ORB) >= SPIRIT_ORB_QTY then
        return true
    end
    local ok, err = MineCrafting.unlock()
    if not ok then return false, err end
    return MineCrafting.farmSpiritOrbs(SPIRIT_ORB_QTY)
end

local function farmFuchsiaDye()
    bot.drop.add({ "Pink Coral", "Amaranth Flower", DYE })
    while bot.inventory.count(DYE) < DYE_QTY do
        local ok, err = Class.runQuest(1487, {
            { map = "natatorium", monster = "Anglerfish",
                item = "Pink Coral", qty = 3 },
            { map = "bloodtuskwar", monster = "Chaotic Vulture",
                item = "Amaranth Flower", qty = 5 },
        }, { register_rewards = true, skipCompleted = false })
        if not ok then return false, err end
        print("PinkBladeOfDestruction: Fuchsia Dye "
            .. bot.inventory.count(DYE) .. "/" .. DYE_QTY)
    end
    return true
end

local function farmZealousBadges()
    while bot.inventory.count(BADGE) < BADGE_QTY do
        local ok, err = Class.runQuest(7616, {
            { map = "techdungeon", monster = "Kalron the Cryptborg",
                item = "Immutable Dedication", qty = 7 },
            { map = "techdungeon", monster = "DoomBorg Guard",
                item = "Paladin Armor Scraps", qty = 30 },
        }, { register_rewards = true, skipCompleted = false })
        if not ok then return false, err end
        print("PinkBladeOfDestruction: Zealous Badge "
            .. bot.inventory.count(BADGE) .. "/" .. BADGE_QTY)
    end
    return true
end

function M.main()
    if bot.inventory.owns(BLADE) then
        print("PinkBladeOfDestruction: already owned")
        return true
    end
    if not DoomwoodPart3.main() then
        print("PinkBladeOfDestruction: Doomwood Part 3 did not complete")
        return false
    end
    bot.drop.add({ DYE, BADGE, BLADE })
    -- 7650 shares slot 363 value 25 with Doomwood Part 3's finale (7653),
    -- so chain completion alone would skip the quest and never offer the blade.
    local ok, err = Class.runQuest(BLADE_QUEST, {
        { run = farmFuchsiaDye },
        { run = ensureMineCrafting },
        { run = farmZealousBadges },
        { map = "undergroundlabb", monster = "Ultra BrutalCorn",
            item = "Unicorn Essence", qty = 5 },
        { map = "undergroundlabb", monster = "Ultra Battle Gem",
            item = "Gem Power", qty = 5 },
    }, { choice = BLADE, register_rewards = true, skipCompleted = false })
    if not ok then
        print("PinkBladeOfDestruction: " .. tostring(err))
        print("PinkBladeOfDestruction: not acquired")
        return false
    end
    if not bot.inventory.owns(BLADE) then
        -- The blade lands on the floor, not straight in the bag:
        -- claim it explicitly and give the pickup time to land.
        bot.drop.pickup({ BLADE })
        if not Shared.waitFor(BLADE, 1, { timeout = 30000 }) then
            print("PinkBladeOfDestruction: the blade did not arrive after the turn-in "
                .. "(check bag space -- it may be on the floor where you "
                .. "turned in; free a slot, pick it up, and rerun)")
            return false
        end
    end
    print("PinkBladeOfDestruction: acquired")
    return true
end

M.getPBoD = M.main

if IS_MAIN then
    M.main()
end

return M
