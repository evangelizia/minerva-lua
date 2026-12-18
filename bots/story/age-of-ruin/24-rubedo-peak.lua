--- name: Rubedo Peak
--- keywords: story, age of ruin, rubedo peak, rubedopeak

-- Rubedo Peak, ported from CoreAOR.RubedoPeak.
-- Quest 10714 faces the Rubedo Match in rubedopeak.
-- Fights with the equipped class.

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
    if not ok then error("RubedoPeak: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function run()
    if completedBefore(10714) then
        print("RubedoPeak: already complete")
        return
    end

    killQuest(10714, "rubedopeak", {
        { monster = "Rubedo Match", item = "Rubedo Ashes", qty = 2 },
    })

    print("RubedoPeak: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
