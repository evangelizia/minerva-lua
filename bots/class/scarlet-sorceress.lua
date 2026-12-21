--- name: Scarlet Sorceress Class
--- keywords: scarlet sorceress, scarletsorceress, class, blood sorceress, tower of mirrors, towerofmirrors, throne of darkness, quest 6236
--- select[Rank up to 10]: Yes, No

-- Scarlet Sorceress class unlock, ported from
-- Other/Classes/ScarletSorceress.cs (GetSSorc) in refs/skua-scripts:
-- acquire the Blood Sorceress class (bots/class/blood-sorceress,
-- which runs the Shatterglass Maze and Tower of Mirrors story),
-- rank it to 10, farm to level 50, then turn in quest 6236
-- (Blood Sorceress to Scarlet Sorceress) at the Thief of Hearts in
-- towerofmirrors; the turn-in pays Scarlet Sorceress (0 AC).
-- Cross-checked against the wiki (tools/aqw-wiki: Scarlet
-- Sorceress (0 AC), Blood Sorceress) and QuestData in refs:
-- quest 6236 consumes 1x Blood Sorceress (36298) and rewards
-- Scarlet Sorceress (42992).
--
-- Quest 6236 shares chain slot 211 at value 35 with quest 5332,
-- the last Tower of Mirrors quest, so chain-completed reads true
-- as soon as the story is done whether or not 6236 was ever turned
-- in. The turn-in below forces the run with skipCompleted = false.
--
-- The Blood Sorceress is ranked to 10 before the turn-in, as in
-- Skua (its stack must reach 302,500 CP), regardless of the Rank
-- up to 10 option, which ranks the Scarlet Sorceress itself. The
-- rank-up leaves it worn and an equipped requirement cannot
-- turn in, so it comes off by swapping to another owned class:
-- the server refuses to unequip the only armor to naked, which
-- is what Skua's gear restore after its rank-up achieves.
--
-- Not ported: Skua's Lucky enhancements of both classes and its
-- relogin around the Blood Sorceress enhancement. Enhancement is
-- skipped here; the class points rank-ups are kept.
--
-- M.getScarletSorceress(opts) is exported for scripts that need
-- the class; opts.rankUp (default true) ranks Scarlet Sorceress
-- to 10 after the turn-in, and also ranks an already-owned copy.
-- opts.story (default true) passes through to the Blood Sorceress
-- step's story chapters.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local RankUp = require("bots.farm.rank-up-class")
local Leveling = require("bots.farm.leveling")
local BloodSorceress = require("bots.class.blood-sorceress")

local CLASS = "Scarlet Sorceress"
local CLASS_ITEM = 42992
local BASE_CLASS = "Blood Sorceress"
local QUEST = 6236
local QUEST_MAP = "towerofmirrors"
local REQUIRED_LEVEL = 50
local VARIANTS = { CLASS, "Scarlet Sorceress (AC)", "Scarlet Sorceress (0 AC)" }

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ownedVariant()
    if bot.inventory.owns(CLASS_ITEM) then return CLASS end
    for _, name in ipairs(VARIANTS) do
        if bot.inventory.owns(name) then return name end
    end
    return nil
end

-- A turn-in refuses equipped requirements, and the Blood
-- Sorceress rank-up leaves the base class worn, so take it off
-- before quest 6236. An armor class cannot be unequipped to
-- naked (the server refuses it), so swap to the class worn
-- before the Blood Sorceress step, or any other owned class.
local function baseClassOff(previousClass)
    local function off()
        return bot.inventory.count(BASE_CLASS, "equipped") == 0
    end
    local function waitOff()
        local spent = 0
        while not off() and spent < 5000 do
            spent = spent + bot.wait(250)
        end
        return off()
    end
    if off() then return true end
    bot.inventory.unequip(BASE_CLASS)
    if waitOff() then return true end
    local candidates = {}
    if previousClass ~= nil and previousClass ~= ""
        and previousClass ~= BASE_CLASS then
        candidates[#candidates + 1] = previousClass
    end
    for _, name in ipairs({ "Warrior", "Mage", "Rogue", "Healer",
        "Guardian", "No Class" }) do
        candidates[#candidates + 1] = name
    end
    for _, name in ipairs(candidates) do
        if bot.inventory.owns(name) then
            local equipped = Class.equipClass(name)
            if equipped and waitOff() then return true end
        end
    end
    return false, BASE_CLASS .. " is still equipped; equip any "
        .. "other class and rerun"
end

function M.getScarletSorceress(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    local already = ownedVariant()
    if already then
        print("Scarlet Sorceress: already owned")
        if rankUp and not RankUp.rankUpClass(already, { label = "Scarlet Sorceress" }) then
            return false, "Scarlet Sorceress owned but rank 10 not reached"
        end
        return true
    end

    local previousClass = bot.player.class
    local ok, err = BloodSorceress.getBloodSorceress({
        story = opts.story,
        rankUp = true,
    })
    if not ok then
        return false, "Blood Sorceress: " .. tostring(err)
    end

    if (bot.player.level or 0) < REQUIRED_LEVEL then
        if not Leveling.main(REQUIRED_LEVEL) then
            return false, "level " .. REQUIRED_LEVEL .. " not reached"
        end
    end

    ok, err = baseClassOff(previousClass)
    if not ok then return false, err end

    local arrived = bot.travel(QUEST_MAP)
    if arrived == false then
        return false, "could not join " .. QUEST_MAP .. " for quest " .. QUEST
    end

    bot.drop.add(CLASS_ITEM)
    local turned, turnErr = Class.runQuest(QUEST, {}, {
        skipCompleted = false,
        register_rewards = true,
    })
    if not turned then
        return false, "quest " .. QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not ownedVariant()
        and not Shared.waitFor(CLASS_ITEM, 1, { timeout = 5000 }) then
        return false, "Scarlet Sorceress did not arrive after quest " .. QUEST
    end
    print("Scarlet Sorceress: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Scarlet Sorceress" }) then
        return false, "Scarlet Sorceress acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getScarletSorceress

function M.main()
    local ok, err = M.getScarletSorceress({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Scarlet Sorceress: " .. tostring(err))
        print("Scarlet Sorceress: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
