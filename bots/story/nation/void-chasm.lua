--- name: Void Chasm
--- keywords: void chasm, voidchasm, story, nation, nulgath, carcano, jadzia

-- Void Chasm, ported from Story/Nation/VoidChasm.cs: quests
-- 9543-9552 (chain slot 540, values 11-20) in voidchasm, ending
-- at Famiglia di Carcano (9552). Runs Void Refuge first, the way
-- Skua calls it. Items, quantities and map nodes come from the
-- quest definitions; the multi-node quests (9546, 9549, 9551)
-- click whole node lists, so they use Shared.collectSends.
-- Skua's EquipClass(Solo) swaps are not ported, as in the other
-- saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local VoidRefuge = require("bots.story.nation.void-refuge")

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
    { id = 9543, steps = {
        { map = "voidchasm", monster = "Paladin Ascendant",
            item = "Ascendant's Pendant", qty = 5 },
    } },
    { id = 9544, steps = {
        { map = "voidchasm", monster = "Nation Outrider",
            item = "Outrider's Chainlink", qty = 9 },
    } },
    { id = 9545, steps = {
        collectStep("voidchasm", {
            { send = 12619, item = "Spatial Tear Examined", qty = 6 },
        }),
        { map = "voidchasm", monster = "Paladin Ascendant",
            item = "Alberic Seal", qty = 3 },
    } },
    { id = 9546, steps = {
        collectSendsStep("voidchasm", { 12620, 12621 }, {
            { item = "Talk to Jadzia", qty = 1 },
            { item = "Childhood Notebook", qty = 1 },
        }),
    } },
    { id = 9547, steps = {
        collectStep("voidchasm", {
            { send = 12622, item = "Talk to Ana", qty = 1 },
        }),
        { map = "voidchasm", monster = "Nation Outrider",
            item = "Outrider's Keepsake", qty = 4 },
    } },
    { id = 9548, steps = {
        { map = "voidchasm", monster = "Void Fang",
            item = "Serpentine Fang", qty = 30 },
    } },
    { id = 9549, steps = {
        collectSendsStep("voidchasm", { 12623, 12627, 12628 }, {
            { item = "Listen to the 1st Hushed", qty = 1 },
            { item = "Listen to the 2nd Hushed", qty = 1 },
            { item = "Listen to the 3rd Hushed", qty = 1 },
        }),
        { map = "voidchasm", monster = "The Hushed",
            item = "Phantom's Sigh", qty = 5 },
    } },
    { id = 9550, steps = {
        collectStep("voidchasm", {
            { send = 12624, item = "Torn Page", qty = 4 },
        }),
        { map = "voidchasm", monster = "The Hushed",
            item = "Blank Contract", qty = 3 },
        { map = "voidchasm", monster = "Void Fang",
            item = "Fiendish Sinew", qty = 6 },
    } },
    { id = 9551, steps = {
        collectSendsStep("voidchasm", { 12625, 12626 }, {
            { item = "Read Completed Notebook", qty = 1 },
            { item = "Speak to the Fiend Void", qty = 1 },
        }),
        { map = "voidchasm", monster = "Carnage",
            item = "Voided Blood Sample", qty = 1 },
    } },
    { id = 9552, steps = {
        { map = "voidchasm", monster = "Carcano",
            item = "Carcano Defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(9552)) then
        print("VoidChasm: already complete")
        return true
    end
    VoidRefuge.main()
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("VoidChasm: " .. tostring(err))
            print("VoidChasm: not complete")
            return false
        end
    end
    print("VoidChasm: complete")
    return true
end

M.voidChasm = M.main

if IS_MAIN then
    M.main()
end

return M
