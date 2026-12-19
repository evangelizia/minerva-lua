--- name: Terces Invasion
--- keywords: terces invasion, tercesinvasion, story, nation, nulgath, jadzia, swordmaiden

-- Terces Invasion, ported from Story/Nation/TercesInvasion.cs:
-- quests 10572-10581 (chain slot 628, values 1-10) in
-- tercesinvasion, ending at The Swordmaiden (10581). Runs Terces
-- Archive first, the way Skua calls it. Items, quantities and
-- map nodes come from the quest definitions; Nulgath's
-- Contingency Plan (10578) clicks three nodes whose pairing is
-- not one-to-one, so it uses Shared.collectSends. The repeatable
-- Blood From the Void farm (10582/10583) is not story and lives
-- in the reagent farms. Skua's EquipClass(Farm/Solo) swaps are
-- not ported, as in the other saga ports.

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
    { id = 10572, steps = {
        { map = "tercesinvasion", monster = "Bloodthirsty Void",
            item = "Living Fang", qty = 15 },
    } },
    { id = 10573, steps = {
        { map = "tercesinvasion", monster = "Vampiric Devourer",
            item = "Vampiric Tongue", qty = 6 },
    } },
    { id = 10574, steps = {
        { map = "tercesinvasion", monster = "Void Cultist",
            item = "Cultist's Brain", qty = 2 },
    } },
    { id = 10575, steps = {
        collectStep("tercesinvasion", {
            { send = 15432, item = "Rescue Oblivion", qty = 1 },
        }),
        { map = "tercesinvasion", monster = "Archfiend Casimir",
            item = "Archfiend Casimir Defeated", qty = 1 },
    } },
    { id = 10576, steps = {
        collectStep("tercesinvasion", {
            { send = 15433, item = "Rescue Carnage", qty = 1 },
        }),
        { map = "tercesinvasion", monster = "Archfiend Vigneron",
            item = "Archfiend Vigneron Defeated", qty = 1 },
    } },
    { id = 10577, steps = {
        { map = "tercesinvasion", monster = "Rodeleros Soldier",
            item = "Tainted Air", qty = 6 },
    } },
    { id = 10578, steps = {
        collectSendsStep("tercesinvasion", { 15434, 15435, 15436 }, {
            { item = "Find Kidnapped Friend", qty = 1 },
            { item = "Find Imprisoned Friend", qty = 1 },
            { item = "Find Captive Friend", qty = 1 },
        }),
    } },
    { id = 10579, steps = {
        { map = "tercesinvasion", monster = "Elemental Fiend",
            item = "Harsh Wind", qty = 6 },
    } },
    { id = 10580, steps = {
        { map = "tercesinvasion", monster = "Rodeleros Soldier",
            item = "Still Air", qty = 2 },
        { map = "tercesinvasion", monster = "Elemental Fiend",
            item = "Windblades", qty = 1 },
    } },
    { id = 10581, steps = {
        { map = "tercesinvasion", monster = "Archfiend Rodeleros",
            item = "Archfiend Rodeleros Defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(10581)) then
        print("TercesInvasion: already complete")
        return true
    end
    if not TercesArchive.main() then
        print("TercesInvasion: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("TercesInvasion: " .. tostring(err))
            print("TercesInvasion: not complete")
            return false
        end
    end
    print("TercesInvasion: complete")
    return true
end

M.tercesInvasion = M.main

if IS_MAIN then
    M.main()
end

return M
