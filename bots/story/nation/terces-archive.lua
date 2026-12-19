--- name: Terces Archive
--- keywords: terces archive, tercesarchive, story, nation, nulgath, oblivion

-- Terces Archive, ported from Story/Nation/tercesarchive.cs:
-- quests 10549-10557 (chain slot 584, values 11-19) in
-- tercesarchive, ending at Adimonde's Invitation (10557). Runs
-- Oblivion Tundra first, the way Skua calls it. Items,
-- quantities and map nodes come from the quest definitions; The
-- Fiend is in the Details (10552) clicks two nodes whose pairing
-- is not one-to-one, so it uses Shared.collectSends. Skua's
-- EquipClass(Farm/Solo) swaps are not ported, as in the other
-- saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local OblivionTundra = require("bots.story.nation.oblivion-tundra")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local function collectSendsStep(map, sends, items)
    return { run = function()
        return Shared.collectSends(map, sends, items, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 10549, steps = {
        { map = "tercesarchive", monster = "Oblivion Magus",
            item = "Darkened Soul", qty = 12 },
    } },
    { id = 10550, steps = {
        { map = "tercesarchive", monster = "Fiendish Devourer",
            item = "Devourer Tongues", qty = 12 },
    } },
    { id = 10551, steps = {
        { map = "tercesarchive", monster = "Fiendish Devourer",
            item = "Devourer Throat", qty = 3 },
        { map = "tercesarchive", monster = "Oblivion Magus",
            item = "Oblivion Nihil", qty = 3 },
    } },
    { id = 10552, steps = {
        collectSendsStep("tercesarchive", { 15393, 15394 }, {
            { item = "Recover Experiment Log", qty = 1 },
            { item = "Talk to Carnage", qty = 1 },
        }),
    } },
    { id = 10553, steps = {
        { map = "tercesarchive", monster = "Wasted Clone",
            item = "Lumpy Clone Organ", qty = 6 },
    } },
    { id = 10554, steps = {
        { map = "tercesarchive", monster = "Nightmare Fiend",
            item = "Nightmarish Mass", qty = 3 },
    } },
    { id = 10555, steps = {
        { map = "tercesarchive", monster = "Wasted Clone",
            item = "Cloned Face", qty = 3 },
        { map = "tercesarchive", monster = "Nightmare Fiend",
            item = "Nightmarish Scream", qty = 6 },
    } },
    { id = 10556, steps = {
        { map = "tercesarchive", monster = "Fiend of Voracity",
            item = "Fiend of Voracity Defeated", qty = 1 },
    } },
    { id = 10557, steps = {
        collectStep("tercesarchive", {
            { send = 15395, item = "Approach the Fiend's Void", qty = 1 },
        }),
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(10557)) then
        print("TercesArchive: already complete")
        return true
    end
    if not OblivionTundra.main() then
        print("TercesArchive: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("TercesArchive: " .. tostring(err))
            print("TercesArchive: not complete")
            return false
        end
    end
    print("TercesArchive: complete")
    return true
end

M.tercesArchive = M.main

if IS_MAIN then
    M.main()
end

return M
