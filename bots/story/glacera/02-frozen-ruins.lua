--- name: Frozen Ruins
--- keywords: frozen ruins, glacera, story, frozenruins, scythe of vengeance, frostspawn general

-- Frozen Ruins, the second Glacera segment, ported from
-- GlaceraStory.FrozenRuins, Glacera, Glacera1 and FrozenRuins2 in
-- refs/skua-scripts: quests 3941-3954 (chain slot 187, values 1-14)
-- across frozenruins and glacera, ending at FrostSpawn General
-- Takedown. Skua's duplicate FrostRuins section repeats 3951-3954
-- and is not ported; Glacera() also gates on 3950 before Glacera1
-- runs it in Skua, so this file gates on the segment end (3954)
-- instead. A Frosty Welcome (3947) ends in a cutscene cell in
-- Skua, which jumps back to Enter/Spawn there; the afterTurnIn
-- step does the same here. Items, quantities and map nodes come
-- from the quest definitions; Skua's EquipClass swaps are not
-- ported, as in the other saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local FrozenTower = require("bots.story.glacera.01-frozen-tower")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local function leaveCutsceneCell()
    bot.travel("glacera", "Enter", "Spawn")
    return true
end

local QUESTS = {
    { id = 3941, steps = {
        { map = "frozenruins", monster = "Frost Fangbeast",
            item = "Frostspawn Fangbeasts slain", qty = 10 },
    } },
    { id = 3942, steps = {
        { map = "frozenruins", monster = "Frost Reaper",
            item = "Frostspawn Reapers slain", qty = 6 },
    } },
    { id = 3943, steps = {
        { map = "frozenruins", monster = "Frost Reaper",
            item = "FrostSpawn Flesh", qty = 3 },
    } },
    { id = 3944, steps = {
        { map = "frozenruins", monster = "Frost Reaper",
            item = "Whetu Wairua", qty = 13 },
    } },
    { id = 3945, steps = {
        collectStep("frozenruins", {
            { send = 3050, item = "Snow Diamond Dust", qty = 10 },
        }),
        { map = "frozenruins", monster = "Frozen Moglinster",
            item = "Frostbreath Weed", qty = 5 },
    } },
    { id = 3946, steps = {
        { map = "frozenruins", monster = "Frost Reaper",
            item = "Mercury", qty = 1 },
    } },
    { id = 3947, steps = {
        collectStep("glacera", {
            { send = 3048, item = "Ice Planet Reached", qty = 1 },
        }),
    }, opts = { afterTurnIn = leaveCutsceneCell } },
    { id = 3948, steps = {
        { map = "glacera", monster = "Frost Invader",
            item = "Ice Fortress Key", qty = 1 },
    } },
    { id = 3949, steps = {
        collectStep("glacera", {
            { send = 3049, item = "Boulder Shifted", qty = 6 },
        }),
    } },
    { id = 3950, steps = {
        collectStep("glacera", {
            { send = 3047, item = "Scythe of Vengeance", qty = 1 },
        }),
    } },
    { id = 3951, steps = {
        { map = "frozenruins", monster = "Frost Invader",
            item = "Ice Beast Destroyed", qty = 10 },
    } },
    { id = 3952, steps = {
        { map = "frozenruins", monster = "Frost Fangbeast",
            item = "Fangbeast defeated", qty = 10 },
    } },
    { id = 3953, steps = {
        { map = "frozenruins", monster = "Frost Reaper",
            item = "Reaper Ravaged", qty = 10 },
    } },
    { id = 3954, steps = {
        { map = "frozenruins", monster = "Frost General",
            item = "FrostSpawn General defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(3954)) then
        print("FrozenRuins: already complete")
        return true
    end
    if not FrozenTower.main() then
        print("FrozenRuins: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("FrozenRuins: " .. tostring(err))
            print("FrozenRuins: not complete")
            return false
        end
    end
    print("FrozenRuins: complete")
    return true
end

M.frozenRuins = M.main

if IS_MAIN then
    M.main()
end

return M
