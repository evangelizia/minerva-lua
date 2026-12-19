--- name: Fiend Void
--- keywords: fiend void, fiendvoid, story, nation, nulgath, casimir

-- Fiend Void, ported from Story/Nation/FiendVoid.cs: quests
-- 10560-10569 (chain slot 584, values 20-29) in fiendvoid,
-- ending at I Know, Therefore I Suffer (10569). Runs Terces
-- Archive first, the way Skua calls it. Items, quantities and
-- map nodes come from the quest definitions; Blood Cultivation
-- (10562) clicks two nodes whose pairing is not one-to-one, so
-- it uses Shared.collectSends. Skua's EquipClass(Farm/Solo)
-- swaps are not ported, as in the other saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local TercesArchive = require("bots.story.nation.terces-archive")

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
    { id = 10560, steps = {
        { map = "fiendvoid", monster = "Blood Fiend",
            item = "Blood Clots", qty = 12 },
    } },
    { id = 10561, steps = {
        { map = "fiendvoid", monster = "The Hushed",
            item = "Hushed Silenced", qty = 6 },
    } },
    { id = 10562, steps = {
        collectSendsStep("fiendvoid", { 15413, 15415 }, {
            { item = "Find Blood Cocoon", qty = 1 },
            { item = "Talk to Stray Hushed", qty = 1 },
        }),
    } },
    { id = 10563, steps = {
        { map = "fiendvoid", monster = "The Hushed",
            item = "Acrid Smoke", qty = 3 },
        { map = "fiendvoid", monster = "Blood Fiend",
            item = "Ball of Veins", qty = 6 },
    } },
    { id = 10564, steps = {
        { map = "fiendvoid", monster = "Blood Coccoon",
            item = "Bloodstained Silk", qty = 1 },
    } },
    { id = 10565, steps = {
        { map = "fiendvoid", monster = "Void Fang",
            item = "Void Hide", qty = 6 },
    } },
    { id = 10566, steps = {
        collectStep("fiendvoid", {
            { send = 15414, item = "Talk to Drained Hushed", qty = 1 },
        }),
        { map = "fiendvoid", monster = "Arachnid Seeker",
            item = "Crystalized Pupa", qty = 9 },
    } },
    { id = 10567, steps = {
        { map = "fiendvoid", monster = "Crystalized Coccoon",
            item = "Crystalized Silk", qty = 1 },
    } },
    { id = 10568, steps = {
        { map = "fiendvoid", monster = "Void Fang",
            item = "Mutated Scales", qty = 2 },
        { map = "fiendvoid", monster = "Arachnid Seeker",
            item = "Seeker Legs", qty = 40 },
    } },
    { id = 10569, steps = {
        { map = "fiendvoid", monster = "Archfiend Casimir",
            item = "Archfeind Casimir Defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(10569)) then
        print("FiendVoid: already complete")
        return true
    end
    if not TercesArchive.main() then
        print("FiendVoid: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("FiendVoid: " .. tostring(err))
            print("FiendVoid: not complete")
            return false
        end
    end
    print("FiendVoid: complete")
    return true
end

M.fiendVoid = M.main

if IS_MAIN then
    M.main()
end

return M
