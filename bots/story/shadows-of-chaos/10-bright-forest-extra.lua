--- name: BrightForestExtra
--- keywords: story, shadows of chaos, brightforestextra, bright forest extra, shadowflame dragon

-- BrightForestExtra, ported from CoreSoC.BrightForestExtra.
-- Quests 7767-7768 back in brightforest, facing the ShadowFlame
-- Dragon again. 7768 needs the dragon informed (x1 off the
-- dragon) and its troops informed (x30 off Shadowflame Scouts,
-- as the BrightForest merge scrap farm hunts them).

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
    if not ok then error("BrightForestExtra: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function run()
    if completedBefore(7768) then
        print("BrightForestExtra: already complete")
        return
    end

    killQuest(7767, "brightforest", {
        { monster = "ShadowFlame Dragon", item = "ShadowFlame Dragon Slain", qty = 1 },
    })
    killQuest(7768, "brightforest", {
        { monster = "ShadowFlame Dragon",
          item = "ShadowFlame Dragon \"Informed\"", qty = 1 },
        { monster = "Shadowflame Scout",
          item = "ShadowFlame Troops \"Informed\"", qty = 30 },
    })
    print("BrightForestExtra: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
