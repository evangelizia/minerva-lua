--- name: Tibicenas
--- keywords: story, chaos, tibicenas, sandsea, 13 lords of chaos

-- Tibicenas, the seventh Lord of Chaos, ported from Core13LoC.Tibicenas.
-- Quests 930-1005 run in order through Sandsea and the Pyramid, ending with
-- the Tibicenas fight in djinn under the shared helpers.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function questData(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return nil end
    return q.data()
end

local function setChainValue(id)
    if not bot.isHost() then return end
    local data = questData(id)
    if not data or not data.slot or data.slot < 0 or not data.value then
        error("Tibicenas: quest " .. id .. " has no chain slot", 0)
    end
    local ok, err = pcall(engine.call, "call", "world.setQuestValue", { data.slot, data.value })
    if not ok then
        error("Tibicenas: quest " .. id .. " chain value did not update: " .. tostring(err), 0)
    end
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Tibicenas: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q, wait_rewards)
    if not q then return end
    local ok, err = Shared.turnIn(q,
        { wait_rewards = wait_rewards, register_rewards = true })
    if not ok then
        error("Tibicenas: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Tibicenas: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function mapQuest(id, map, collect)
    completeQuest(id, map, { { collect = collect } })
end

local function run()
    if completedBefore(1005) then
        print("Tibicenas: already complete")
        return
    end

    mapQuest(930, "sandport", {
        { send = 251, item = "Sandsea Port Explored", qty = 1 },
    })
    killQuest(931, "sandport", {
        { monster = "Sandshark", item = "Sandshark Tooth", qty = 8 },
    })
    killQuest(932, "sandport", {
        { monster = "Tomb Robber", item = "Robbed Tomb Robber", qty = 10 },
    })
    killQuest(933, "sandport", {
        { monster = "Tomb Robber", item = "Precious Sandsea Relic", qty = 14 },
    })
    -- Quest 934 has two requirements sharing a name, so hunt each by item id.
    completeQuest(934, "sandport", {
        { monster = "Sell-Sword Leader", item = 29373, qty = 1,
            cell = "r6", pad = "Left" },
        { monster = "Horc Sell-Sword", item = 6686, qty = 3,
            cell = "r5", pad = "Left" },
    })
    setChainValue(4614)

    killQuest(967, "pyramid", {
        { monster = "Golden Scarab", item = "Golden Scarab Shell", qty = 8 },
    })
    killQuest(968, "pyramid", {
        { monster = "Anubis Deathguard", item = "Freed Anubis Spirit", qty = 10 },
    })
    killQuest(969, "pyramid", {
        { monster = "Mummy", item = "Triple Ply Mummy Wrap", qty = 7 },
    })
    killQuest(970, "pyramid", {
        { monster = "Golden Scarab", item = "Pharaoh Key Fragment", qty = 4 },
    })
    mapQuest(971, "pyramid", {
        { send = 304, item = "Sek Duat Confronted", qty = 1 },
    })
    killQuest(972, "wanders", {
        { monster = "Kalestri Worshiper", item = "Dark Medallion", qty = 8,
            cell = "r2", pad = "Right" },
    })
    killQuest(973, "wanders", {
        { monster = "Kalestri Hound", item = "Hound Defeated", qty = 10,
            cell = "r3", pad = "Right" },
    })
    killQuest(974, "wanders", {
        { monster = "Kalestri Hound", item = "Evil Essence", qty = 10,
            cell = "r3", pad = "Right" },
    })
    killQuest(975, "wanders", {
        { monster = "Lotus Spider", item = "Spider Defeated", qty = 10,
            cell = "r5", pad = "Right" },
    })
    mapQuest(976, "wanders", {
        { send = 306, item = "Chamber Discovered", qty = 1 },
    })
    killQuest(977, "wanders", {
        { monster = "Lotus Spider", item = "Dreamsand", qty = 1,
            cell = "r5", pad = "Right" },
    })
    killQuest(978, "wanders", {
        { monster = "Sek-Duat", item = "Sek-Duat Defeated", qty = 1,
            cell = "Boss", pad = "Left" },
    })

    mapQuest(995, "sandcastle", {
        { send = 361, item = "Sand Castle Explored", qty = 1 },
    })
    killQuest(996, "sandcastle", {
        { monster = "War Hyena", item = "War Hyena Pelt", qty = 10 },
    })
    killQuest(997, "sandcastle", {
        { monster = "War Mummy", item = "Zahart's Plans", qty = 1 },
    })
    killQuest(998, "sandcastle", {
        { monster = "War Hyena", item = "Gate Gem", qty = 5 },
    })
    killQuest(999, "sandcastle", {
        { monster = "Chaos Sphinx", item = "Sphinx Defeated", qty = 1 },
    })

    killQuest(1000, "djinn", {
        { monster = "Lamia", item = "Lamia Snakeskin", qty = 10 },
    })
    killQuest(1001, "sandsea", {
        { monster = "Desert Vase", item = "Freed Air Djinn", qty = 5 },
    })
    killQuest(1002, "sandsea", {
        { monster = "Bupers Camel", item = "Hump of Clay", qty = 7 },
    })
    killQuest(1003, "djinn", {
        { monster = "Harpy", item = "Harpy Feather", qty = 10 },
    })
    mapQuest(1004, "djinn", {
        { send = 370, item = "Portal Mist Placed", qty = 5 },
    })
    killQuest(1005, "djinn", {
        { monster = "Tibicenas", item = "Defeated Tibicenas", qty = 1 },
    })
    print("Tibicenas: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
