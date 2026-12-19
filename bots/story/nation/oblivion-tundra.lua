--- name: Oblivion Tundra
--- keywords: oblivion tundra, obliviontundra, story, nation, nulgath, hushed

-- Oblivion Tundra, ported from Story/Nation/OblivionTundra.cs:
-- quests 10036-10045 (chain slot 584, values 1-10) in
-- obliviontundra, ending at Remember to Breathe (10045). Runs
-- Deleuze Tundra first (which runs Void Chasm and Void Refuge),
-- the way Skua calls it: this chain hangs off slot 540 being
-- finished. Items, quantities and map nodes come from the quest
-- definitions; the two-node quests (10037, 10041) click whole
-- node lists, so they use Shared.collectSends. Skua's
-- EquipClass(Farm/Solo) swaps are not ported, as in the other
-- saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local DeleuzeTundra = require("bots.story.nation.deleuze-tundra")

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
    { id = 10036, steps = {
        collectStep("obliviontundra", {
            { send = 14064, item = "Talk to Carnage", qty = 1 },
        }),
        { map = "obliviontundra", monster = "Empty Creature",
            item = "Pale Pelt", qty = 12 },
    } },
    { id = 10037, steps = {
        collectSendsStep("obliviontundra", { 14065, 14066 }, {
            { item = "Gather Sinew", qty = 5 },
            { item = "Place Rope", qty = 1 },
        }),
    } },
    { id = 10038, steps = {
        { map = "obliviontundra", monster = "Hushed",
            item = "Primordial Ooze", qty = 6 },
    } },
    { id = 10039, steps = {
        { map = "obliviontundra", monster = "Hushed",
            item = "Soiled Contract", qty = 2 },
        { map = "obliviontundra", monster = "Empty Creature",
            item = "Gray Meat", qty = 4 },
    } },
    { id = 10040, steps = {
        { map = "obliviontundra", monster = "Withered Archfiend",
            item = "Withered Remains", qty = 1 },
    } },
    { id = 10041, steps = {
        collectSendsStep("obliviontundra", { 14067, 14068 }, {
            { item = "Examine Candles", qty = 3 },
            { item = "Find Lost Expeditioner", qty = 1 },
        }),
    } },
    { id = 10042, steps = {
        { map = "obliviontundra", monster = "Oblivion Magus",
            item = "Magus' Darkness", qty = 6 },
    } },
    { id = 10043, steps = {
        { map = "obliviontundra", monster = "Ettin Fiend",
            item = "Fiend's Antlers", qty = 6 },
    } },
    { id = 10044, steps = {
        { map = "obliviontundra", monster = "Oblivion Magus",
            item = "Magus' Gray Soul", qty = 6 },
        { map = "obliviontundra", monster = "Ettin Fiend",
            item = "Ettin Core", qty = 3 },
    } },
    { id = 10045, steps = {
        { map = "obliviontundra", monster = "Archfiend Oblivion",
            item = "Archfiend Oblivion Defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(10045)) then
        print("OblivionTundra: already complete")
        return true
    end
    if not DeleuzeTundra.main() then
        print("OblivionTundra: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("OblivionTundra: " .. tostring(err))
            print("OblivionTundra: not complete")
            return false
        end
    end
    print("OblivionTundra: complete")
    return true
end

M.oblivionTundra = M.main

if IS_MAIN then
    M.main()
end

return M
