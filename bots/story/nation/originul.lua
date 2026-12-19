--- name: Originul
--- keywords: originul, story, nation, nulgath, inquisitor, fiend

-- Originul, ported from Story/Nation/Originul.cs: quests
-- 7881-7889 (chain slot 387, values 1-9) in originul, ending at
-- Break their Muti-kneecaps (7889). Items and quantities come
-- from the quest definitions. Skua's EquipClass(Farm/Solo)
-- swaps are not ported, as in the other saga ports.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local QUESTS = {
    { id = 7881, steps = {
        { map = "originul", monster = "Inquisitor Guard",
            item = "Inquisitor Guards Defeated", qty = 4 },
    } },
    { id = 7882, steps = {
        { map = "originul", monster = "Inquisitor Captain",
            item = "Inquisitor Captains Defeated", qty = 3 },
    } },
    { id = 7883, steps = {
        { map = "originul", monster = "Grand Inquisitor",
            item = "Grand Inquisitor Defeated", qty = 1 },
    } },
    { id = 7884, steps = {
        { map = "originul", monster = "Inquisitor Guard",
            item = "Guard Bone Dust", qty = 5 },
        { map = "originul", monster = "Inquisitor Captain",
            item = "Captain Bone Dust", qty = 4 },
        { map = "originul", monster = "Grand Inquisitor",
            item = "Grand Inquisitor Bone Dust", qty = 1 },
    } },
    { id = 7885, steps = {
        { map = "originul", monster = "Bloodfiend",
            item = "Bloodfiends Trained", qty = 5 },
    } },
    { id = 7886, steps = {
        { map = "originul", monster = "Bloodfiend",
            item = "Fiend Shards Collected", qty = 3 },
    } },
    { id = 7887, steps = {
        { map = "originul", cell = "r7", pad = "Left", monster = "Dreadfiend",
            item = "Dreadfiend Executed", qty = 5 },
    } },
    { id = 7888, steps = {
        { map = "originul", monster = "Fiend Champion",
            item = "Champion Defeated", qty = 1 },
    } },
    { id = 7889, steps = {
        { map = "originul", cell = "r10", pad = "Top", monster = "Bloodfiend",
            item = "Mutineer Crushed", qty = 25 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(7889)) then
        print("Originul: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("Originul: " .. tostring(err))
            print("Originul: not complete")
            return false
        end
    end
    print("Originul: complete")
    return true
end

M.originul = M.main

if IS_MAIN then
    M.main()
end

return M
