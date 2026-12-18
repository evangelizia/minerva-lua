--- name: Shadow War
--- keywords: story, shadows of war, shadowwar, shadowflame

-- Shadow War, the opening of Shadows of War, ported from CoreSoW.ShadowWar.
-- Quests 6846-6852 defend the village in Shadowwar, then face Malgor.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("ShadowWar: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ShadowWar: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ShadowWar: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function travel(map)
    local arrived, joinErr = bot.travel(map)
    if arrived == false then
        error("ShadowWar: could not join " .. tostring(map) .. ": " .. tostring(joinErr), 0)
    end
    if bot.player.map == nil
        or tostring(bot.player.map):lower() ~= tostring(map):lower() then
        error("ShadowWar: could not join " .. tostring(map), 0)
    end
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ShadowWar: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function run()
    if completedBefore(6852) then
        print("ShadowWar: already complete")
        return
    end

    killQuest(6846, "shadowwar", {
        { monster = "Shadowflame Slasher", item = "Shadow Medal", qty = 5 },
    })
    killQuest(6847, "shadowwar", {
        { monster = "Seed Spitter", item = "Seed Spitter Oil", qty = 5 },
    })
    killQuest(6848, "shadowwar", {
        { monster = "Shadowflame Slasher", item = "Mega Shadow Medal", qty = 3 },
    })
    killQuest(6849, "shadowwar", {
        { monster = "Umbral Goo", item = "Shadow Samples", qty = 5 },
    })
    killQuest(6850, "shadowwar", {
        { monster = "Shadowflame Slasher", item = "Shadow Medal", qty = 5 },
    })
    killQuest(6851, "shadowwar", {
        { monster = "Shadowflame Scout", item = "Useful Clue", qty = 3 },
    })
    killQuest(6852, "malgor", {
        { monster = "Malgor", item = "Defeat Malgor", qty = 1 },
    })
    travel("whitemap")
    print("ShadowWar: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
