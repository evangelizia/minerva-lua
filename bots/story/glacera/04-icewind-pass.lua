--- name: Icewind Pass
--- keywords: icewind pass, icewindpass, glacera, story, icewind war, karok, soricomorpha, frostspawn medal

-- Icewind Pass, the fourth Glacera segment, ported from
-- GlaceraStory.IceWindPass in refs/skua-scripts: quests 5587-5601
-- (chain slot 225) from icewindpass into the icewindwar war,
-- ending at What is THAT? (5601). Keep the Frostspawn Away!
-- (5595) and Take a Break from Fighting (5596) carry no chain
-- slot; a rerun that stops before 5601 redoes them, which is
-- harmless. The four war quests (5597-5600) all share slot value
-- 9, so the first turn-in reads the others as chain-completed:
-- they run with skipCompleted = false, the way Skua accepts and
-- completes all four together. They are also the quests behind
-- bots/rep/glacera. Items, quantities and map nodes come from
-- the quest definitions; Skua's EquipClass swaps are not ported,
-- as in the other saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Northstar = require("bots.story.glacera.03-northstar")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

-- The war quests share one slot value: turning in any of them
-- sets it, so chain completion cannot tell the others apart.
local WAR_OPTS = { skipCompleted = false, waitChain = false, register_rewards = true }

local QUESTS = {
    { id = 5587, steps = {
        collectStep("icewindpass", {
            { send = 5074, item = "Tuning Crystal Placed", qty = 5 },
        }),
    } },
    { id = 5588, steps = {
        { map = "icewindpass", monster = "Glacial Elemental",
            item = "Elemental Ice", qty = 7 },
    } },
    { id = 5589, steps = {
        collectStep("icewindpass", {
            { send = 5075, item = "Frozen Mana", qty = 5 },
        }),
        { map = "icewindpass", monster = "Glacial Elemental",
            item = "Iced Mana", qty = 9 },
    } },
    { id = 5590, steps = {
        { map = "icewindpass", monster = "Polar Golem",
            item = "Living Snow", qty = 8 },
    } },
    { id = 5591, steps = {
        { map = "icewindpass", monster = "Frost Invader",
            item = "Frostspawn Slain", qty = 6 },
    } },
    { id = 5592, steps = {
        { map = "icewindpass", monster = "Frostspawn Symbiote",
            item = "Frostspawn Symbiote Slain", qty = 1 },
    } },
    { id = 5593, steps = {
        { map = "icewindpass", monster = "Frost Invader",
            item = "Frostspawn Slain", qty = 7 },
    } },
    { id = 5594, steps = {
        { map = "icewindpass", monster = "Frostspawn Horror",
            item = "Frostspawn Horror Slain", qty = 1 },
    } },
    { id = 5595, steps = {
        { map = "icewindpass", monster = "Frost Invader",
            item = "Frost Invader Slain", qty = 5 },
        { map = "icewindpass", monster = "Frostspawn Troll",
            item = "Frostspawn Troll Slain", qty = 5 },
    } },
    { id = 5596, steps = {
        { map = "icewindpass", monster = "Polar Golem",
            item = "Living Snow", qty = 3 },
        { map = "icewindpass", monster = "Glacial Elemental",
            item = "Elemental Icicles", qty = 3 },
    } },
    { id = 5597, steps = {
        { map = "icewindwar", monster = "Glaceran Defender",
            item = "Frostspawn Medal", qty = 10 },
    }, opts = WAR_OPTS },
    { id = 5598, steps = {
        { map = "icewindwar", monster = "Glaceran Defender",
            item = "Mega Frostspawn Medal", qty = 5 },
    }, opts = WAR_OPTS },
    { id = 5599, steps = {
        { map = "icewindwar", monster = "Frost Invader",
            item = "World Ender Medal", qty = 10 },
    }, opts = WAR_OPTS },
    { id = 5600, steps = {
        { map = "icewindwar", monster = "Frost Invader",
            item = "Mega World Ender Medal", qty = 5 },
    }, opts = WAR_OPTS },
    { id = 5601, steps = {
        { map = "icewindwar", monster = "Soricomorpha",
            item = "Soricomorpha Defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(5601)) then
        print("IcewindPass: already complete")
        return true
    end
    if not Northstar.main() then
        print("IcewindPass: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("IcewindPass: " .. tostring(err))
            print("IcewindPass: not complete")
            return false
        end
    end
    print("IcewindPass: complete")
    return true
end

M.iceWindPass = M.main

if IS_MAIN then
    M.main()
end

return M
