--- name: Bamboozle
--- keywords: story, nation, bamboozle, cragglerock, craggle rock, sandsea, quest

-- Bamboozle quest line, ported from Story/Nation/Bamboozle.cs: the
-- CraggleRock chain quests (slot 338) from Star of the Sandsea (7277) to
-- Time Quartz (7292), worked in order. Each gem step farms its gem through
-- the matching Trade quest first when the gem is not already held, then
-- turns the chain quest in for it. Skua sends UpdateQuest(976) before the
-- Star hunt and UpdateQuest(935) before the Understone trade; both only
-- move their chain forward here.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

-- A chain quest is done once its slot has reached the quest's own value.
local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id)
    if not q then
        error("Bamboozle: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q, wait_rewards)
    local ok, err = Shared.turnIn(q,
        { wait_rewards = wait_rewards, register_rewards = true })
    if not ok then
        error("Bamboozle: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps, wait_rewards)
    local ok, err = Shared.completeQuest(id, map, steps, {
        wait_rewards = wait_rewards,
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Bamboozle: " .. tostring(err), 0) end
end

-- Skua sends UpdateQuest(id) before some hunts; only move the chain forward.
local function updateChain(questId)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        print("Bamboozle: quest " .. questId .. " did not load: " .. tostring(why))
        return false
    end
    local data = q.data()
    if not data or not data.slot or not data.value then
        print("Bamboozle: quest " .. questId .. " has no chain slot")
        return false
    end
    if bot.questValue(data.slot) >= data.value then return true end
    engine.send("updateQuest", data.slot, data.value)
    if not q.waitChain(3000) then
        print("Bamboozle: quest " .. questId .. " chain value did not update")
    end
    return true
end

local function runSteps(map, steps)
    for _, step in ipairs(steps) do
        if step.collect then
            local ok, err = Shared.collectMapItems(map, step.collect)
            if not ok then error("Bamboozle: " .. tostring(err), 0) end
        else
            local ok, err = Shared.huntItem(map, step)
            if not ok then
                error("Bamboozle: hunt for " .. step.item .. " failed: "
                    .. tostring(err), 0)
            end
        end
    end
end

-- One gem step: farm the gem through its Trade quest when it is not held,
-- then turn the chain quest in for it.
local function pairQuest(chainId, tradeId, gem, tradeMap, steps, force)
    if completedBefore(chainId) and not force then return end
    if bot.inventory.count(gem) < 1 then
        local trade = accept(tradeId)
        runSteps(tradeMap, steps)
        turnIn(trade, true)
    end
    turnIn(accept(chainId), true)
end

local function run()
    if completedBefore(7292) then
        print("Bamboozle: already complete")
        return
    end

    bot.drop.add({
        "Floozer", "Ice Diamond", "Dark Bloodstone", "Songstone",
        "Butterfly Sapphire", "Understone", "Rainbow Moonstone", "Time Quartz",
    })

    if not completedBefore(7277) then
        updateChain(976)
        completeQuest(7277, "wanders", {
            { cell = "r2", pad = "Down", monster = "Kalestri Worshiper",
                item = "Star of the Sandsea", qty = 1 },
        }, true)
    end

    pairQuest(7278, 7279, "Ice Diamond", "kingcoal", {
        { cell = "r1", pad = "Left", item = "Frozen Coal", qty = 10 },
    })

    pairQuest(7280, 7281, "Dark Bloodstone", "safiria", {
        { monster = "Blood Maggot", item = "Blood Gem", qty = 10 },
    })

    completeQuest(7282, "brightfall", {
        { monster = "Painadin Overlord", item = "Doomstone", qty = 1 },
    }, false)

    completeQuest(7283, "timevoid", {
        { monster = "Unending Avatar", item = "Void Opal", qty = 1 },
    }, false)

    completeQuest(7284, "downward", {
        { collect = { { send = 6908, item = "Mana Crystal", qty = 1 } } },
    }, false)

    pairQuest(7285, 7297, "Songstone", "mythsong", {
        { collect = { { send = 6909, item = "Shards of Song", qty = 15 } } },
    })

    pairQuest(7286, 7287, "Butterfly Sapphire", "bloodtusk", {
        { monster = "Trollola Plant", item = "Butterfly Bloom", qty = 15 },
    })

    if not completedBefore(7288) then
        updateChain(935)
        pairQuest(7288, 7289, "Understone", "battleunderc", {
            { cell = "Enter", pad = "Spawn", item = "Fluorite Shard", qty = 10 },
        })
    end

    if not completedBefore(7290) or bot.inventory.count("Floozer") < 1 then
        pairQuest(7290, 7291, "Rainbow Moonstone", "earthstorm", {
            { monster = "Diamond Golem", item = "Chip of Diamond", qty = 1 },
            { monster = "Emerald Golem", item = "Chip of Emerald", qty = 1 },
            { monster = "Ruby Golem", item = "Chip of Ruby", qty = 1 },
            { monster = "Sapphire Golem", item = "Chip of Sapphire", qty = 1 },
        }, true)
    end

    completeQuest(7292, "thespan", {
        { collect = { { send = 6910, item = "Time Quartz", qty = 1 } } },
    }, true)

    print("Bamboozle: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
