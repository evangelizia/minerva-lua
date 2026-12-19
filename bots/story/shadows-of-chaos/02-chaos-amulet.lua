--- name: Chaos Amulet
--- keywords: story, shadows of chaos, chaos amulet, goldun, shadow medal

-- Chaos Amulet, ported from CoreSoC.ChaosAmulet.
-- Quests 7685-7688 in chaosamulet. The medal quests 7685-7686 only
-- run while 7687 is still locked: they are what unlocks it.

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
    if not ok then error("ChaosAmulet: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function run()
    if completedBefore(7688) then
        print("ChaosAmulet: already complete")
        return
    end

    if not bot.quest(7687).isUnlocked() then
        if not bot.quest(7686).isUnlocked() then
            killQuest(7685, "chaosamulet", {
                { monster = "Shadowflame Scout", item = "Shadow Medal", qty = 5 },
            })
        end
        killQuest(7686, "chaosamulet", {
            { monster = "Shadowflame Scout", item = "Mega Shadow Medal", qty = 3 },
        })
    end
    killQuest(7687, "chaosamulet", {
        { monster = "Goldun", item = "Goldun Defeated", qty = 1 },
    })
    killQuest(7688, "chaosamulet", {
        { monster = "Goldun", item = "Goldun Defeated", qty = 1 },
        { monster = "Shadowflame Berserker", item = "Minion Quelled", qty = 30 },
    })
    print("ChaosAmulet: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
