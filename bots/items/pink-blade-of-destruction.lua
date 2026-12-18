--- name: Pink Blade of Destruction
--- keywords: pink blade of destruction, pbod, blade, weapon, item, forging a friendship, fuchsia dye, zealous badge

-- Pink Blade of Destruction, ported from
-- Other/Weapons/PinkBladeofDestruction.cs: Doomwood Part 3 first
-- (bots/story/doomwood-part-3), then Forging a Friendship (7650) --
-- 50 Fuchsia Dye farmed on Pink-a-licious Prowl (1487, 10 a turn-in),
-- the mine-crafting unlock plus 500 Spirit Orbs on the 2082/2083
-- turn-ins the way ArchPaladin farms them (Skua's SoulSearching boss
-- loop is not ported), 5 Zealous Badges on A Solemn Favor (7616), and
-- the Unicorn Essence and Gem Power hunts in undergroundlabb. The
-- wiki's Fuchsia Dye and Zealous Badge pages confirm both loop
-- rewards and their use in Forging a Friendship; quantities come
-- from the quest definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local DoomwoodPart3 = require("bots.story.doomwood-part-3")
local Shared = require("lib.shared")

local BLADE = "Pink Blade of Destruction"
local BLADE_QUEST = 7650
local DYE = "Fuchsia Dye"
local DYE_QTY = 50
local BADGE = "Zealous Badge"
local BADGE_QTY = 5
local SPIRIT_ORB = "Spirit Orb"
local SPIRIT_ORB_QTY = 500

local function buyQuestItem(shop, map, item)
    if bot.inventory.count(item) >= 1 then return true end
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(item)
        if not ok then return false, err end
        local spent = 0
        while bot.inventory.count(item, "equipped") > 0 and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        if bot.inventory.count(item, "equipped") > 0 then
            return false, tostring(item) .. " is still equipped"
        end
    end
    if Shared.ensureBag(item, 1) then return true end
    local before = bot.inventory.count(item)
    local called, bought, err = pcall(function()
        return bot.shop(shop, map):buy(item, 1)
    end)
    if not called then
        return false, "shop " .. shop .. " failed: " .. tostring(bought)
    end
    if not bought then return false, tostring(err) end
    if not Shared.waitFor(item, before + 1, { timeout = 5000 }) then
        return false, tostring(item) .. " did not arrive after buying it"
    end
    return true
end

local ORB_QUESTS = {
    { id = 2082, item = "Undead Essence", qty = 25 },
    { id = 2083, item = "Bone Dust", qty = 40 },
}

local function farmSpiritOrbs(qty)
    if bot.inventory.count(SPIRIT_ORB) >= qty then return true end
    bot.drop.add({ SPIRIT_ORB, "Undead Essence", "Bone Dust" })
    print("PinkBladeOfDestruction: farming " .. qty .. " Spirit Orb (holding "
        .. bot.inventory.count(SPIRIT_ORB) .. ")")
    while bot.inventory.count(SPIRIT_ORB) < qty do
        for _, need in ipairs(ORB_QUESTS) do
            if bot.inventory.count(SPIRIT_ORB) >= qty then break end
            local q, acceptErr = Shared.acceptQuest(need.id)
            if not q then
                return false, "quest " .. need.id .. " did not accept: "
                    .. tostring(acceptErr)
            end
            local target = bot.inventory.count(need.item) + need.qty
            local ok, err = Shared.huntInCell("battleunderb", "Enter", "Spawn",
                "Skeleton Warrior", need.item, target, { timeout = false })
            if not ok then return false, err end
            local before = bot.inventory.count(SPIRIT_ORB)
            local turned, turnErr = Shared.turnIn(q, {
                choice = q.rewardChoice(SPIRIT_ORB),
                register_rewards = true,
                wait_rewards = false,
            })
            if not turned then
                return false, "quest " .. need.id .. " turn-in failed: "
                    .. tostring(turnErr)
            end
            if not Shared.waitFor(SPIRIT_ORB, before + 1, { timeout = 10000 }) then
                return false, "Spirit Orb did not arrive after quest "
                    .. need.id .. " turn-in"
            end
            print("PinkBladeOfDestruction: Spirit Orb "
                .. bot.inventory.count(SPIRIT_ORB) .. "/" .. qty)
        end
    end
    return true
end

-- CoreBLOD.UnlockMineCrafting plus the 500 orbs Forging a Friendship
-- eats: handle and medal from the doomwood shop, the two essence/dust
-- quests, then 100 Spirit Orbs and a Celestial Compass for 2084.
local function ensureMineCrafting()
    if Shared.chainCompleted(bot.quest(2084))
        and bot.inventory.count(SPIRIT_ORB) >= SPIRIT_ORB_QTY then
        return true
    end
    print("PinkBladeOfDestruction: unlocking mine-crafting (2066-2084)")
    local chain = {
        { id = 2066, steps = {
            { run = function()
                return buyQuestItem(276, "doomwood",
                    "Blinding Light of Destiny Handle")
            end },
        } },
        { id = 2067, steps = {
            { run = function()
                return buyQuestItem(276, "doomwood", "Bonegrinder Medal")
            end },
        } },
        { id = 2082, steps = {
            { map = "battleunderb", monster = "Skeleton Warrior",
                item = "Undead Essence", qty = 25 },
        }, opts = { choice = SPIRIT_ORB } },
        { id = 2083, steps = {
            { map = "battleunderb", monster = "Skeleton Warrior",
                item = "Bone Dust", qty = 40 },
        }, opts = { choice = SPIRIT_ORB } },
        { id = 2084, steps = {
            { run = function() return farmSpiritOrbs(100) end },
            { map = "timevoid", monster = "Ephemerite",
                item = "Celestial Compass", qty = 1 },
        } },
    }
    for _, entry in ipairs(chain) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then return false, err end
    end
    return farmSpiritOrbs(SPIRIT_ORB_QTY)
end

local function farmFuchsiaDye()
    bot.drop.add({ "Pink Coral", "Amaranth Flower", DYE })
    while bot.inventory.count(DYE) < DYE_QTY do
        local ok, err = Class.runQuest(1487, {
            { map = "natatorium", monster = "Anglerfish",
                item = "Pink Coral", qty = 3 },
            { map = "bloodtuskwar", monster = "Chaotic Vulture",
                item = "Amaranth Flower", qty = 5 },
        }, { register_rewards = true })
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
        })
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
    local ok, err = Class.runQuest(BLADE_QUEST, {
        { run = farmFuchsiaDye },
        { run = ensureMineCrafting },
        { run = farmZealousBadges },
        { map = "undergroundlabb", monster = "Ultra BrutalCorn",
            item = "Unicorn Essence", qty = 5 },
        { map = "undergroundlabb", monster = "Ultra Battle Gem",
            item = "Gem Power", qty = 5 },
    }, { choice = BLADE, register_rewards = true })
    if not ok then
        print("PinkBladeOfDestruction: " .. tostring(err))
        print("PinkBladeOfDestruction: not acquired")
        return false
    end
    if not bot.inventory.owns(BLADE) then
        if not Shared.waitFor(BLADE, 1, { timeout = 5000 }) then
            print("PinkBladeOfDestruction: the blade did not arrive after the turn-in")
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
