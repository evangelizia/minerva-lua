--- name: Fiend Past
--- keywords: fiend past, fiendpast, story, nation, nulgath, dage the lich

-- Fiend Past, ported from Story/Nation/FiendPast.cs: quests
-- 8478-8494 (chain slot 443, values 1-17) in fiendpast, ending
-- at Defeat Dage the Lich (8494). The repeatable Service to the
-- Nation (8495) shares value 17 and is not part of the storyline
-- Skua runs; the segment gate reads 8494. Items, quantities and
-- map nodes come from the quest definitions. Skua reloads the
-- map before Defeat Baelgar (8489); the r11 hunt travels there
-- anyway here. EquipClass swaps are not ported, as in the other
-- saga ports (Skua has none here).

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 8478, steps = {
        { map = "fiendpast", monster = "Newborn Fiend",
            item = "Newborn Fiends Defeated", qty = 6 },
    } },
    { id = 8479, steps = {
        { map = "fiendpast", monster = "Hex Fiend",
            item = "Hex Fiend Defeated", qty = 6 },
    } },
    { id = 8480, steps = {
        { map = "fiendpast", monster = "Hex Fiend",
            item = "Grunts Trained", qty = 10 },
    } },
    { id = 8481, steps = {
        { map = "fiendpast", monster = "Fiend Champion",
            item = "Champion Defeated", qty = 1 },
    } },
    { id = 8482, steps = {
        { map = "fiendpast", monster = "DoomBringer",
            item = "DoomBringer Defeated", qty = 6 },
    } },
    { id = 8483, steps = {
        collectStep("fiendpast", {
            { send = 9556, item = "Reinforcements Summoned", qty = 3 },
        }),
    } },
    { id = 8484, steps = {
        { map = "fiendpast", monster = "Doom Wraith",
            item = "Doom Wraith Defeated", qty = 6 },
    } },
    { id = 8485, steps = {
        { map = "fiendpast", monster = "Scarvitas",
            item = "Scarvitas Defeated", qty = 1 },
    } },
    { id = 8486, steps = {
        collectStep("fiendpast", {
            { send = 9557, item = "Seals Replaced", qty = 4 },
        }),
        { map = "fiendpast", monster = "Avarice Guard",
            item = "Guard Energy Collected", qty = 8 },
    } },
    { id = 8487, steps = {
        { map = "fiendpast", monster = "Void Fiend",
            item = "Void Fiend Defeated", qty = 10 },
    } },
    { id = 8488, steps = {
        { map = "fiendpast", monster = "Avarice",
            item = "Avarice Imprisoned", qty = 1 },
    } },
    { id = 8489, steps = {
        { map = "fiendpast", cell = "r11", pad = "Left", monster = "Baelgar",
            item = "Baelgar Defeated", qty = 1 },
    } },
    { id = 8490, steps = {
        { map = "fiendpast", monster = "Proto-Legion Knight",
            item = "Proto-Legion Knight Defeated", qty = 6 },
    } },
    { id = 8491, steps = {
        { map = "fiendpast", monster = "Nation Defector",
            item = "Nation Defectors Defeated", qty = 6 },
    } },
    { id = 8492, steps = {
        collectStep("fiendpast", {
            { send = 9558, item = "Wards Dismissed", qty = 6 },
        }),
    } },
    { id = 8493, steps = {
        collectStep("fiendpast", {
            { send = 9559, item = "Door Unlocked", qty = 1 },
        }),
        { map = "fiendpast", monster = "Nation Defector",
            item = "Forces Defeated", qty = 12 },
        { map = "fiendpast", monster = "Proto-Legion Knight",
            item = "Dage's Key", qty = 1 },
    } },
    { id = 8494, steps = {
        { map = "fiendpast", monster = "Dage the Lich",
            item = "Dage Defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(8494)) then
        print("FiendPast: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("FiendPast: " .. tostring(err))
            print("FiendPast: not complete")
            return false
        end
    end
    print("FiendPast: complete")
    return true
end

M.fiendPast = M.main

if IS_MAIN then
    M.main()
end

return M
