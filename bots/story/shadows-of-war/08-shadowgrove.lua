--- name: Shadowgrove
--- keywords: story, shadows of war, shadowgrove, arcangrove, dragonlord

-- Shadowgrove, ported from CoreSoW.Shadowgrove.
-- Quests 6993-6999 defend Arcangrove from the shadow dragonlords.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Shadowgrove: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function run()
    if completedBefore(6999) then
        print("Shadowgrove: already complete")
        return
    end

    killQuest(6993, "shadowgrove", {
        { monster = "Shadow Dragonlord", item = "Dragonlord Medal", qty = 5 },
    })
    killQuest(6994, "shadowgrove", {
        { monster = "Shadow Wyvern", item = "Dragonscale Powder", qty = 5 },
    })
    killQuest(6995, "shadowgrove", {
        { monster = "Shadow Dragonlord", item = "Mega Dragonlord Medal", qty = 3 },
    })
    killQuest(6996, "shadowgrove", {
        { monster = "Shadow Wyvern", item = "Dragon Oil", qty = 3 },
    })
    killQuest(6997, "shadowgrove", {
        { monster = "Mutant Shadow Dragon", item = "Mutated Dragon Head", qty = 5 },
    })
    killQuest(6998, "shadowgrove", {
        { cell = "r9", pad = "Left", monster = "Mutant Shadow Dragon",
          item = "Mutant Dragon Oil", qty = 3 },
    })
    killQuest(6999, "shadowgrove", {
        { monster = "Titan Shadow Dragonlord",
          item = "Titan Shadow Dragonlord Defeated", qty = 1 },
    })
    print("Shadowgrove: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
