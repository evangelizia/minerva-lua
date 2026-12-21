--- name: Living Dungeon
--- keywords: story, queen of monsters, living dungeon, livingdungeon, tree titan, treetitanbattle, summer 2015, extra, drayko, dakka

-- Living Dungeon, ported from QueenofMonsters/Extra/LivingDungeon.cs
-- (the same run as CoreSummer.LivingDungeon). Quest 4348 is the
-- accept-and-turn-in chain opener, then 4349-4364 in livingdungeon
-- (4362 in treetitanbattle). The 4377-4384 rerun quests follow: each
-- runs only while its reward is still missing, ending at the Dragon
-- vs Titan rematch (4384). Each rerun consumes the previous reward, so
-- Skua's nested inventory checks carry over as a later-reward guard:
-- a quest runs only while its own reward and every later reward are
-- missing, which is what makes a resumed chain skip the quests it
-- already passed instead of trying to re-accept them. Its
-- "Drarko's Medalion" pickup typo is not ported; rewards are registered
-- and waited on through the turn-in. Single-monster quests read their items and
-- quantities from the quest turn-in definition, the way Skua's
-- KillQuest farms the live requirements. Fights with the equipped
-- class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")

local LABEL = "LivingDungeon"
local MAP = "livingdungeon"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
end

-- A single-monster kill quest: the drop comes from the quest's turn-in
-- definition instead of a hardcoded item name.
local function killQuest(id, map, monster)
    local quest = bot.quest(id)
    local known, why = quest.ensureKnown()
    if not known then
        error(LABEL .. ": quest " .. id .. " did not load: "
            .. tostring(why), 0)
    end
    local data = quest.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        error(LABEL .. ": quest " .. id
            .. " has no turn-in requirements", 0)
    end
    local steps = {}
    for _, need in ipairs(needs) do
        steps[#steps + 1] = {
            monster = monster,
            item = need.item,
            qty = need.qty or 1,
        }
    end
    completeQuest(id, map, steps)
end

local function huntQuest(id, map, steps)
    completeQuest(id, map, steps)
end

-- One rerun quest from the 4377 chain: Skua runs it while its reward is
-- missing, even when the quest was already turned in once (the reward
-- may have been spent), so completion is not skipped here.
local function rewardQuest(id, reward, steps)
    if bot.inventory.count(reward) >= 1 then return end
    print(LABEL .. ": " .. reward .. " not found, finding it for you")
    local ok, err = Class.runQuest(id, steps, {
        skipCompleted = false,
        waitChain = false,
        register_rewards = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
    if not Shared.waitFor(reward, 1, { timeout = 10000 }) then
        error(LABEL .. ": " .. reward
            .. " did not arrive after quest " .. id, 0)
    end
end

local function run()
    if completedBefore(4384) then
        print(LABEL .. ": already complete")
        return
    end

    -- Titan Hollow: the chain opener is accept and turn in, no hunt.
    completeQuest(4348, MAP, {})

    killQuest(4349, MAP, "Root of Evil")
    killQuest(4350, MAP, "Seed Spitter")
    huntQuest(4351, MAP, {
        { monster = "Evil Plant Horror", item = "It's a CLUE!", qty = 10 },
    })
    killQuest(4352, MAP, "Weeping Widowmaker")
    killQuest(4353, MAP, "Chia Warrior")
    huntQuest(4354, MAP, {
        { monster = "Titan Decay", item = "Titan Decay defeated", qty = 5 },
        { monster = "Seed Spitter", item = "Seed Spitter de-seeded", qty = 5 },
        { monster = "Evil Plant Horror",
            item = "Evil Plant Horror defeated", qty = 5 },
    })
    killQuest(4355, MAP, "Evil Tree Faerie")
    killQuest(4356, MAP, "Vulchurion")
    huntQuest(4357, MAP, {
        { monster = "Evil Plant Horror", item = "Magic Tree Bark", qty = 10 },
    })
    huntQuest(4358, MAP, {
        { monster = "Evil Plant Horror", item = "Titan's Heart", qty = 1 },
    })
    killQuest(4359, MAP, "Drayko")
    huntQuest(4360, MAP, {
        { monster = "Evil Plant Horror", item = "Monsters defeated", qty = 15 },
    })
    huntQuest(4361, MAP, {
        { monster = "Evil Plant Horror",
            item = "Tree Titan Brain Chunk", qty = 10 },
    })
    killQuest(4362, "treetitanbattle", "Dakka the Dire Dragon")
    killQuest(4363, MAP, "Lil' Poot")
    killQuest(4364, MAP, "Epic Drop")

    local reruns = {
        { id = 4377, reward = "Wooden Ring", steps = {
            { map = MAP, monster = "Root of Evil",
                item = "Wooden Ring Piece", qty = 5 },
        } },
        { id = 4378, reward = "Salad!", steps = {
            { map = MAP, monster = "Evil Plant Horror",
                item = "Evil Plant Horror Leaf", qty = 6 },
        } },
        { id = 4379, reward = "Weeping Widowmaker Bone", steps = {
            { map = MAP, monster = "Weeping Widowmaker",
                item = "Widowmaker deboned", qty = 5 },
        } },
        { id = 4380, reward = "Chia in a pot!", steps = {
            { map = MAP, monster = "Chia Warrior",
                item = "Chia Warrior defeated", qty = 3 },
        } },
        { id = 4381, reward = "Fairy Phone", steps = {
            { map = MAP, monster = "Evil Tree Faerie",
                item = "Fairy Purse", qty = 5 },
        } },
        { id = 4382, reward = "Vulchurion Quill", steps = {
            { map = MAP, monster = "Vulchurion",
                item = "Vulchurion Feather", qty = 3 },
        } },
        { id = 4383, reward = "Drayko's Medallion", steps = {
            { map = MAP, monster = "Drayko",
                item = "Drayko Defeated... again", qty = 1 },
        } },
    }
    for index, entry in ipairs(reruns) do
        local laterHeld = false
        for j = index + 1, #reruns do
            if bot.inventory.count(reruns[j].reward) >= 1 then
                laterHeld = true
                break
            end
        end
        if not laterHeld then
            rewardQuest(entry.id, entry.reward, entry.steps)
        end
    end

    -- Dragon vs Titan rematch. The explicit hunt item is Skua's: a
    -- dynamic killQuest would try to farm any bag-item requirement
    -- (the medallion above, if the quest lists it) off Dakka instead.
    huntQuest(4384, "treetitanbattle", {
        { monster = "Dakka the Dire Dragon",
            item = "Dakka Defeated... again", qty = 1 },
    })
    print(LABEL .. ": complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
