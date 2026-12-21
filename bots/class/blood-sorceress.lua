--- name: Blood Sorceress Class
--- keywords: blood sorceress, class, tower of mirrors, towerofmirrors, scarletta, throne of darkness
--- select[Rank up to 10]: Yes, No

-- Blood Sorceress class unlock, ported from
-- Other/Classes/BloodSorceress.cs (GetBSorc) in refs/skua-scripts:
-- hunt Scarletta in towerofmirrors r16 (Top) until the class drops,
-- then rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Blood Sorceress,
-- Scarletta): the level 50 Scarletta in the Tower of Mirrors drops
-- the class; it is the base class for Scarlet Sorceress.
--
-- Skua's standalone assumes the tower cell is reachable; this port
-- runs the Shatterglass Maze and Tower of Mirrors story chapters
-- first (both no-op once complete), because Scarletta's cell sits
-- behind that story. opts.story = false skips them.
--
-- Not ported: Skua's Lucky enhancement of the class after the
-- drop. Enhancement is skipped here, matching the other class
-- ports; fights use the equipped class, so bring a solo-capable
-- class for Scarletta.
--
-- M.getBloodSorceress(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after the hunt,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local ShatterGlassMaze = require("bots.story.throne-of-darkness.12-shatter-glass-maze")
local TowerOfMirrors = require("bots.story.throne-of-darkness.13-tower-of-mirrors")

local CLASS = "Blood Sorceress"
local CLASS_ITEM = 36298
local MAP = "towerofmirrors"
local CELL = "r16"
local PAD = "Top"
local MONSTER = "Scarletta"

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS_ITEM)
end

-- Story chapter modules raise on failure instead of answering false.
local function runStoryChapter(label, main)
    local called, err = pcall(main)
    if not called then
        return false, label .. " did not complete: " .. tostring(err)
    end
    return true
end

function M.getBloodSorceress(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Blood Sorceress: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Blood Sorceress" }) then
            return false, "Blood Sorceress owned but rank 10 not reached"
        end
        return true
    end

    if opts.story ~= false then
        local ok, err = runStoryChapter("Shatterglass Maze", ShatterGlassMaze.main)
        if not ok then return false, err end
        ok, err = runStoryChapter("Tower of Mirrors", TowerOfMirrors.main)
        if not ok then return false, err end
    end

    print("Blood Sorceress: hunting " .. MONSTER .. " in " .. MAP .. " "
        .. CELL .. " for the class")
    local hunted, huntErr = Shared.huntInCell(MAP, CELL, PAD, MONSTER,
        CLASS_ITEM, 1, { timeout = false })
    if not hunted then
        return false, "Blood Sorceress hunt failed: " .. tostring(huntErr)
    end
    if not owned() then
        return false, "Blood Sorceress did not arrive after the hunt"
    end
    print("Blood Sorceress: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Blood Sorceress" }) then
        return false, "Blood Sorceress acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getBloodSorceress

function M.main()
    local ok, err = M.getBloodSorceress({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Blood Sorceress: " .. tostring(err))
        print("Blood Sorceress: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
