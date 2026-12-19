--- name: Northstar
--- keywords: northstar, glacera, story, karok the fallen, syrrus spirit, queens gift

-- Northstar, the third Glacera segment, ported from
-- GlaceraStory.Northstar in refs/skua-scripts: chain slot 187
-- values 15-23 in northstar, ending at Defeat Karok! (3971), which
-- also rewards the Glaceran Key. The execution order follows the
-- slot values, so It's a Trap! (3972), Feast or Famine (3973) and
-- Decipher the Freezing (3974) run before A New Frost Monster
-- (3970). Saving Syrrus' Spirit (3961) clicks three map nodes
-- whose pairing to Journal Page, Plush Bear and Snowdrop Blossom
-- is not one-to-one, so it uses Shared.collectSends the way Skua
-- clicks the whole node list. The interleaved side quests
-- (3955-3957 Tower of Winds merge, 3962-3964, 3967-3969) are not
-- story quests and are not ported. Items and quantities come from
-- the quest definitions; Skua's EquipClass swaps are not ported,
-- as in the other saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local FrozenRuins = require("bots.story.glacera.02-frozen-ruins")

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
    { id = 3958, steps = {
        { map = "northstar", monster = "Monstrous Refugee",
            item = "Monstrous Refugee defeated", qty = 3 },
        { map = "northstar", monster = "Frost Invader",
            item = "Frost Invader defeated", qty = 5 },
    } },
    { id = 3959, steps = {
        { map = "northstar", monster = "Frost Fangbeast",
            item = "FrostSpawn defeated", qty = 7 },
    } },
    { id = 3960, steps = {
        { map = "northstar", monster = "Frost Reaper",
            item = "Frost Reaper Defeated", qty = 10 },
    } },
    { id = 3961, steps = {
        collectSendsStep("northstar", { 3060, 3061, 3073 }, {
            { item = "Journal Page", qty = 5 },
            { item = "Plush Bear", qty = 5 },
            { item = "Snowdrop Blossom", qty = 7 },
        }),
        { map = "northstar", monster = "Frost Reaper",
            item = "Lodestone Piece", qty = 10 },
    } },
    { id = 3972, steps = {
        collectStep("northstar", {
            { send = 3063, item = "It's a Trap!", qty = 10 },
        }),
    } },
    { id = 3973, steps = {
        { map = "northstar", monster = "Frost Fangbeast",
            item = "Frozen Dinners", qty = 10 },
    } },
    { id = 3974, steps = {
        { map = "northstar", monster = "Frost Fangbeast",
            item = "FrostSpawn Spine", qty = 10 },
        { map = "northstar", monster = "Frost Fangbeast",
            item = "FrostSpawn Scale", qty = 10 },
    } },
    { id = 3970, steps = {
        { map = "northstar", monster = "The Queen's Gift",
            item = "Queen's Gift defeated", qty = 1 },
    } },
    { id = 3971, steps = {
        { map = "northstar", monster = "Karok The Fallen",
            item = "Karok defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(3971)) then
        print("Northstar: already complete")
        return true
    end
    if not FrozenRuins.main() then
        print("Northstar: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("Northstar: " .. tostring(err))
            print("Northstar: not complete")
            return false
        end
    end
    print("Northstar: complete")
    return true
end

M.northstar = M.main

if IS_MAIN then
    M.main()
end

return M
