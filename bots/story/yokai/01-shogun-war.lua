--- name: Shogun War
--- keywords: story, yokai, shogun war, shogunwar, jaaku, shadow samurai, orochi, ai no miko

-- ShogunWar, the opening chapter of the Yokai story, ported from
-- Yokai.cs ShogunWar: quests 6450-6461 in ShogunWar (chain slot 277,
-- values 1-10; 6460 and 6461 are unslotted). Skua hunts 6451 by
-- monster MapID and 6459 (Orochi) by MapID with its Solo class
-- equipped; here hunts go by monster name and fights use the
-- equipped class, as in the other saga ports, so bring a
-- solo-capable class for Orochi. Items, quantities, droppers and
-- map nodes cross-checked against the wiki's Ai No Miko's Quests
-- page (the Shogun War section) and the quest definitions; 6456's
-- four spirit sends are not known to pair one-to-one with the
-- Words items they grant, so that step fires all four sends until
-- every item lands, the way Skua's GetMapItems list does.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function collectSendsStep(map, sends, items)
    return { run = function()
        return Shared.collectSends(map, sends, items, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 6450, steps = {
        { map = "shogunwar", monster = "Shadow Samurai",
            item = "Shadow Medallions", qty = 5 },
    } },
    { id = 6451, steps = {
        { map = "shogunwar", monster = "Kijimuna",
            item = "Kijimuna Pollen", qty = 4 },
        { map = "shogunwar", monster = "Reishi",
            item = "Reishi Spores", qty = 4 },
    } },
    { id = 6452, steps = {
        { map = "shogunwar", collect = {
            { send = 5956, item = "Fallen Ally Healed", qty = 5 },
        } },
    } },
    { id = 6453, steps = {
        { map = "shogunwar", monster = "Shadow Samurai",
            item = "Akiba Arrow", qty = 10 },
    } },
    { id = 6454, steps = {
        { map = "shogunwar", monster = "Bamboo Treeant",
            item = "Bamboo Stalk", qty = 10 },
    } },
    { id = 6455, steps = {
        { map = "shogunwar", monster = "Shadow Samurai",
            item = "Empowered Shadow Medallion", qty = 3 },
    } },
    { id = 6456, steps = {
        collectSendsStep("shogunwar", { 5957, 5958, 5959, 5960 }, {
            { item = "Grandmother Aiko's Words", qty = 1 },
            { item = "Great Uncle Hisao's Words", qty = 1 },
            { item = "Auntie Miwa's Words", qty = 1 },
            { item = "Grandfather Shou's Words", qty = 1 },
        }),
    } },
    { id = 6457, steps = {
        { map = "shogunwar", monster = "Reishi",
            item = "Glowing Mushroom Cap", qty = 10 },
    } },
    { id = 6458, steps = {
        { map = "shogunwar", monster = "Bamboo Treeant",
            item = "Bamboo Leaf", qty = 10 },
    } },
    { id = 6459, steps = {
        { map = "shogunwar", monster = "Orochi",
            item = "Orochi Defeated", qty = 1 },
    } },
    { id = 6460, steps = {
        { map = "shogunwar", monster = "Shadow Samurai",
            item = "Shadow Medallions", qty = 10 },
    } },
    { id = 6461, steps = {
        { map = "shogunwar", monster = "Kijimuna",
            item = "Kijimuna Pollen", qty = 3 },
        { map = "shogunwar", monster = "Reishi",
            item = "Glowing Mushroom Cap", qty = 3 },
        { map = "shogunwar", monster = "Bamboo Treeant",
            item = "Bamboo Leaf", qty = 3 },
    } },
}

function M.main()
    -- 6460/6461 are repeatable and unslotted, so they never read completed;
    -- Skua gates on 6459 alone. A later chapter's marker also proves this
    -- one done: slot 277 clears once progress moves on to slot 278.
    if Shared.chainCompleted(bot.quest(6459))
        or Shared.chainCompleted(bot.quest(6472))
        or Shared.chainCompleted(bot.quest(6494)) then
        print("ShogunWar: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("ShogunWar: " .. tostring(err))
            print("ShogunWar: not complete")
            return false
        end
    end
    print("ShogunWar: complete")
    return true
end

if IS_MAIN then
    M.main()
end

return M
