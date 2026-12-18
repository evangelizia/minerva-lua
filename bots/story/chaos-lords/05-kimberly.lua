--- name: Kimberly
--- keywords: story, chaos, kimberly, mythsong, 13 lords of chaos

-- Kimberly, the fifth Lord of Chaos, ported from Core13LoC.Kimberly.
-- Quests 648-710 run in order, with the orchestra cells and the ending
-- against Pony Gary Yellow and Kimberly under the shared helpers.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

-- A chain quest is done once its slot has reached the quest's own value.
local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Kimberly: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q, wait_rewards)
    if not q then return end
    local ok, err = Shared.turnIn(q,
        { wait_rewards = wait_rewards, register_rewards = true })
    if not ok then
        error("Kimberly: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps, wait_rewards)
    local ok, err = Shared.completeQuest(id, map, steps, {
        wait_rewards = wait_rewards,
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Kimberly: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function chainQuest(id, map)
    if completedBefore(id) then return end
    if map and bot.travel(map) == false then
        error("Kimberly: could not join " .. map, 0)
    end
    local q = accept(id)
    if q then turnIn(q) end
end

local function run()
    if completedBefore(710) then
        print("Kimberly: already complete")
        return
    end

    killQuest(648, "stairway", {
        { monster = "Grateful Undead", item = "Grateful Undead Shirt", qty = 4 },
        { monster = "Rock Lobster", item = "Rock Lobster Tail", qty = 4 },
    })
    killQuest(649, "stairway", {
        { monster = "Rock Lobster", item = "Mossy Stone", qty = 5 },
    })
    killQuest(650, "stairway", {
        { monster = "Grateful Undead", item = "Box of Brightburn Matches", qty = 1 },
    })
    killQuest(651, "stairway", {
        { monster = "Elwood Bruise", item = "Defeated Elwood", qty = 1 },
        { monster = "Jake Bruise", item = "Defeated Jake", qty = 1 },
    })
    killQuest(658, "beehive", {
        { monster = "Stinger", item = "Tattered Sting Sweater", qty = 8 },
    })
    killQuest(659, "beehive", {
        { monster = "Killer Queen Bee", item = "Jar of Royal Honey", qty = 1 },
    })
    killQuest(660, "beehive", {
        { cell = "r6", pad = "Right", item = "No Shoes!", qty = 1 },
    })
    chainQuest(661, "beehive")
    killQuest(675, "orchestra", {
        { cell = "R7", pad = "Down", monster = "Mozard", item = "Fire Flea", qty = 10 },
    })
    killQuest(676, "orchestra", {
        { cell = "R4", pad = "Down", monster = "Pachelbel's Cannon",
            item = "Cannon Powder", qty = 1 },
    })
    killQuest(677, "orchestra", {
        { monster = "Mozard", item = "Lucky Mozard Claw", qty = 5 },
    })
    killQuest(678, "orchestra", {
        { monster = "Faust", item = "Faustian Contract", qty = 1 },
    })
    killQuest(4827, "stairway", {
        { monster = "Rock Lobster", item = "Lobster Rocked", qty = 5 },
        { monster = "Grateful Undead", item = "Ungrateful Undead", qty = 5 },
    })
    chainQuest(707)
    killQuest(709, "palooza", {
        { monster = "Pony Gary Yellow", item = "Pony Gary Yellow Defeated", qty = 1 },
    })
    killQuest(710, "palooza", {
        { monster = "Kimberly", item = "Kimberly Defeated", qty = 1 },
    })
    print("Kimberly: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
