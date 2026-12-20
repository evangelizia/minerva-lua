--- name: Lavarun
--- keywords: story, fire island, lavarun, phedra, mega tyndarius

-- Lavarun, ported from CoreFireIsland.Lavarun. Quests
-- 4231, 4232 and 4235 in lavarun, after Fireforge.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Fireforge = require("bots.story.fire-island.05-fireforge")

local LABEL = "Lavarun"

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
        error(LABEL .. ": quest " .. id .. " did not load: " .. tostring(why), 0)
    end
    local data = quest.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        error(LABEL .. ": quest " .. id .. " has no turn-in requirements", 0)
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

local function run()
    if completedBefore(4235) then
        print(LABEL .. ": already complete")
        return true
    end

    Fireforge.main()

    killQuest(4231, "lavarun", "Phedra")
    killQuest(4232, "lavarun", "Mega Tyndarius")
    killQuest(4235, "lavarun", "Firestorm Soldier")
    print(LABEL .. ": complete")
    return true
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
