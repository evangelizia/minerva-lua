--- name: Jadzia
--- keywords: jadzia, story, nation, tercessuinotlim, nulgath, makai

-- Jadzia, ported from Story/Nation/Tercessuinotlim.cs
-- (JadziaQuests): quests 8469-8474 (chain slot 440, values 1-6)
-- hunted across a dozen maps, ending at The Wanderer's Words
-- (8474). The repeatable Room for Improvement (8475) is not part
-- of the storyline Skua runs. Makes sure Tercessuinotlim is
-- unlocked first, since the chain starts and ends there. Items
-- and quantities come from the quest definitions; monster names
-- keep Skua's spellings. Skua's EquipClass(Solo) swaps are not
-- ported, as in the other saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")

local QUESTS = {
    { id = 8469, steps = {
        { map = "tercessuinotlim", monster = "Dark Makai",
            item = "Makai Captured", qty = 15 },
        { map = "chaoslab", monster = "Chaorrupted Moglin",
            item = "Chaorrupted Mutation", qty = 5 },
        { map = "reddeath", monster = "RedDeath Moglin",
            item = "RedDeath Mutation", qty = 5 },
        { map = "reddeath", monster = "Swamp Wraith",
            item = "Wraith Mutation", qty = 5 },
    } },
    { id = 8470, steps = {
        { map = "underworld", monster = "Revontheus",
            item = "Revontheus Reviewed", qty = 1 },
        { map = "underworld", monster = "Bloodfiend",
            item = "Bloodfiend Browbeaten", qty = 20 },
        { map = "underworld", monster = "Dreadfiend of Nulgath",
            item = "Dreadfiend Disciplined", qty = 20 },
        { map = "underworld", monster = "Dilligas",
            item = "Dilligas Demoted", qty = 1 },
        { map = "underworld", monster = "Klunk",
            item = "Klunk Kriticized", qty = 1 },
    } },
    { id = 8471, steps = {
        { map = "pastelia", monster = "Chaos Queen Beleen",
            item = "Insanely Pink Energy", qty = 1 },
        { map = "pastelia", monster = "Happy Cloud",
            item = "Fluffy Pink Energy", qty = 7 },
        { map = "pastelia", monster = "Cutie Makai",
            item = "Cutsey Pink Energy", qty = 8 },
        { map = "sewerpink", monster = "Cutie Grumbley",
            item = "Slimy Pink Energy", qty = 5 },
    } },
    { id = 8472, steps = {
        { map = "fiendshard", monster = "Dirtlicker",
            item = "Dirtlicker's Dignity Decimated", qty = 1 },
        { map = "citadel", monster = "Death's Head",
            item = "Death's Head Demolished", qty = 1 },
        { map = "shadowblast", monster = "CaesarisTheDark",
            item = "Shadowblaster Shamed", qty = 10 },
        { map = "quibblehunt", monster = "Skew",
            item = "Skew Straightened Out", qty = 1 },
        { map = "shadowblast", monster = "Crag and Bamboozle",
            item = "Crag and Bamboozle Cowering", qty = 1 },
        { map = "shadowblast", monster = "Grimlord Boss",
            item = "Grimlord Left Groveling", qty = 1 },
        { map = "tercessuinotlim", monster = "Void Monk",
            item = "Void Warrior Vanquished", qty = 10 },
    } },
    { id = 8473, steps = {
        { map = "fiendshard", cell = "r8", pad = "Left", monster = "Fiend Shard",
            item = "Dirtlicker's Shard Shaving", qty = 3 },
        { map = "fiendshard", cell = "r9", pad = "Left", monster = "Fiend Shard",
            item = "Nulgath's Shard Shaving", qty = 3 },
        { map = "quibblehunt", monster = "RogueFiend",
            item = "Roguefiend Crystal Shaving", qty = 5 },
    } },
    { id = 8474, steps = {
        { map = "hachiko", monster = "Dai Tengu",
            item = "101 Proof Blade Oil", qty = 1 },
        { map = "kitsune", cell = "Boss", pad = "Left", monster = "Kitsune",
            item = "Private Reserve Sake", qty = 1 },
        { map = "tercessuinotlim", monster = "Taro Blademaster",
            item = "The Tale of Taro", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(8474)) then
        print("Jadzia: already complete")
        return true
    end
    if not Tercessuinotlim.ensureUnlocked() then
        print("Jadzia: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("Jadzia: " .. tostring(err))
            print("Jadzia: not complete")
            return false
        end
    end
    print("Jadzia: complete")
    return true
end

M.jadzia = M.main

if IS_MAIN then
    M.main()
end

return M
