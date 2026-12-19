--- name: Ice Dungeon
--- keywords: ice dungeon, icedungeon, glacera, story, glace, abel, kyanos, icy token

-- Ice Dungeon, the last Glacera segment, ported from
-- GlaceraStory.IceDungeon in refs/skua-scripts: quests 7832-7841
-- (chain slot 381) in icedungeon, from the three trials to Icing
-- on the Cake (7841). The Final Trial (7837) and the four repeat
-- quests after it (7838-7841) all carry slot value 6, so chain
-- completion reads 7838-7841 as done the moment the trials end;
-- Skua has the same blind spot and skips them on a rerun. They
-- run here with skipCompleted = false, so a single run always
-- turns them in, and a rerun redoes those repeatable Icy Token
-- quests instead of silently skipping them. Items and quantities
-- come from the quest definitions; Skua's EquipClass swaps are
-- not ported, as in the other saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local IceWindPass = require("bots.story.glacera.04-icewind-pass")

-- 7838-7841 share the slot value 7837 sets, so chain completion
-- cannot tell them apart (see the header).
local TAIL_OPTS = { skipCompleted = false, waitChain = false, register_rewards = true }

local QUESTS = {
    { id = 7832, steps = {
        { map = "icedungeon", monster = "Ice Symbiote",
            item = "Ice Symbiote Shattered", qty = 5 },
        { map = "icedungeon", monster = "Frosted Banshee",
            item = "Frosted Banshee Cloth Scrap", qty = 5 },
        { map = "icedungeon", monster = "Frozen Undead",
            item = "Frozen Undead Laid to Rest", qty = 5 },
    } },
    { id = 7833, steps = {
        { map = "icedungeon", monster = "Spirit of Ice",
            item = "Spirit of Ice Captured", qty = 5 },
        { map = "icedungeon", monster = "Ice Crystal",
            item = "Ice Crystal Collected", qty = 5 },
        { map = "icedungeon", monster = "Frigid Spirit",
            item = "Frigid Spirit Banished", qty = 3 },
    } },
    { id = 7834, steps = {
        { map = "icedungeon", monster = "Living Ice",
            item = "Living Ice Shattered", qty = 5 },
        { map = "icedungeon", monster = "Crystallized Elemental",
            item = "Crystalized Elemental Defeated", qty = 5 },
        { map = "icedungeon", monster = "Frozen Demon",
            item = "Frozen Demon Banished", qty = 3 },
    } },
    { id = 7835, steps = {
        { map = "icedungeon", monster = "Image of Glace",
            item = "Glace's Test Passed", qty = 1 },
    } },
    { id = 7836, steps = {
        { map = "icedungeon", monster = "Abel",
            item = "Abel's Test Passed", qty = 1 },
    } },
    { id = 7837, steps = {
        { map = "icedungeon", monster = "Shade of Kyanos",
            item = "Final Trial Complete", qty = 1 },
    } },
    { id = 7838, steps = {
        { map = "icedungeon", monster = "Frosted Banshee",
            item = "Frosted Banshee Defeated", qty = 10 },
        { map = "icedungeon", monster = "Frozen Undead",
            item = "Frozen Undead Defeated", qty = 10 },
        { map = "icedungeon", monster = "Ice Symbiote",
            item = "Ice Symbiote Defeated", qty = 10 },
    }, opts = TAIL_OPTS },
    { id = 7839, steps = {
        { map = "icedungeon", monster = "Spirit of Ice",
            item = "Spirit of Ice Defeated", qty = 10 },
        { map = "icedungeon", monster = "Ice Crystal",
            item = "Ice Crystal Defeated", qty = 10 },
        { map = "icedungeon", monster = "Frigid Spirit",
            item = "Frigid Spirit Defeated", qty = 10 },
    }, opts = TAIL_OPTS },
    { id = 7840, steps = {
        { map = "icedungeon", monster = "Living Ice",
            item = "Living Ice Defeated", qty = 5 },
        { map = "icedungeon", monster = "Crystallized Elemental",
            item = "Crystallized Elemental Defeated", qty = 5 },
        { map = "icedungeon", monster = "Frozen Demon",
            item = "Frozen Demon Defeated", qty = 5 },
    }, opts = TAIL_OPTS },
    { id = 7841, steps = {
        { map = "icedungeon", monster = "Image of Glace",
            item = "Glace's Approval", qty = 1 },
        { map = "icedungeon", monster = "Abel",
            item = "Abel's Approval", qty = 1 },
        { map = "icedungeon", monster = "Shade of Kyanos",
            item = "Kyanos' Approval", qty = 1 },
    }, opts = TAIL_OPTS },
}

function M.main()
    if not IceWindPass.main() then
        print("IceDungeon: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("IceDungeon: " .. tostring(err))
            print("IceDungeon: not complete")
            return false
        end
    end
    print("IceDungeon: complete")
    return true
end

M.iceDungeon = M.main

if IS_MAIN then
    M.main()
end

return M
