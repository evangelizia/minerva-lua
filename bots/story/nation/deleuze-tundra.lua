--- name: Deleuze Tundra
--- keywords: deleuze tundra, deleuzetundra, story, nation, nulgath, void

-- Deleuze Tundra, ported from Story/Nation/DeleuzeTundra.cs:
-- quests 10023-10031 (chain slot 540, values 21-29) in
-- deleuzetundra, ending at Allure of the Void (10031). Runs Void
-- Chasm first (which runs Void Refuge), the way Skua calls it.
-- Items, quantities and map nodes come from the quest
-- definitions; the two-node quests (10025, 10027) click whole
-- node lists, so they use Shared.collectSends. Skua's
-- EquipClass(Farm/Solo) swaps are not ported, as in the other
-- saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local VoidChasm = require("bots.story.nation.void-chasm")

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
    { id = 10023, steps = {
        { map = "deleuzetundra", monster = "Empty Creature",
            item = "Blackened Eyes", qty = 12 },
    } },
    { id = 10024, steps = {
        { map = "deleuzetundra", monster = "Nation Outrider",
            item = "Faded Brand", qty = 12 },
    } },
    { id = 10025, steps = {
        collectSendsStep("deleuzetundra", { 14048, 14049 }, {
            { item = "Conceal Spines", qty = 5 },
            { item = "Investigate Expeditioner", qty = 1 },
        }),
    } },
    { id = 10026, steps = {
        { map = "deleuzetundra", monster = "Oblivion Magus",
            item = "Magus Tomes", qty = 4 },
    } },
    { id = 10027, steps = {
        collectSendsStep("deleuzetundra", { 14050, 14051 }, {
            { item = "Talk to Carnage", qty = 1 },
            { item = "Talk to Jadzia", qty = 1 },
        }),
    } },
    { id = 10028, steps = {
        collectStep("deleuzetundra", {
            { send = 14052, item = "Place Candles", qty = 1 },
        }),
        { map = "deleuzetundra", monster = "Empty Creature",
            item = "Void Heart", qty = 3 },
    } },
    { id = 10029, steps = {
        collectStep("deleuzetundra", {
            { send = 14053, item = "Purified Bones", qty = 5 },
        }),
        { map = "deleuzetundra", monster = "Nation Outrider",
            item = "Blunt Blade", qty = 15 },
    } },
    { id = 10030, steps = {
        collectStep("deleuzetundra", {
            { send = 14054, item = "Cleanse Expeditioner", qty = 1 },
        }),
        { map = "deleuzetundra", monster = "Oblivion Magus",
            item = "Obliteration Rune", qty = 15 },
    } },
    { id = 10031, steps = {
        { map = "deleuzetundra", monster = "Oblivion's Herald",
            item = "Oblivion's Herald Defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(10031)) then
        print("DeleuzeTundra: already complete")
        return true
    end
    if not VoidChasm.main() then
        print("DeleuzeTundra: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("DeleuzeTundra: " .. tostring(err))
            print("DeleuzeTundra: not complete")
            return false
        end
    end
    print("DeleuzeTundra: complete")
    return true
end

M.deleuzeTundra = M.main

if IS_MAIN then
    M.main()
end

return M
