--- name: Shadowslayer D
--- keywords: story, hollowborn, hollowborn saga, shadowslayer d, shadowslayer, hbchallenge, hollowborn vampire, hollowborn lycan

-- Shadowslayer D, ported from CoreHollowbornStory.ShadowslayerD. Quests
-- 9487-9489 in hbchallenge. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "ShadowslayerD"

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
    if completedBefore(9489) then
        print(LABEL .. ": already complete")
        return true
    end

    killQuest(9487, "hbchallenge", "Sentient Hollow")
    killQuest(9488, "hbchallenge", "Hollowborn Vampire")
    killQuest(9489, "hbchallenge", "Hollowborn Lycan")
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
