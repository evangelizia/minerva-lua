--- name: Shadow Battleon
--- keywords: story, shadow of doom, shadow battleon, shadowbattleon, black friday

-- Shadow Battleon, ported from
-- CoreShadowofDoom.ShadowBattleon. Quests 9422-9427 (chain
-- slot 525) in Shadow Battleon. Fights with the equipped
-- class; Skua's Solo class swap is not ported.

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
    if not ok then error("ShadowBattleon: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function run()
    if completedBefore(9427) then
        print("ShadowBattleon: already complete")
        return
    end

    killQuest(9422, "shadowbattleon", {
        { monster = "Doomed Beast", item = "Mega Shadow Hunt Medal", qty = 3 },
        { monster = "Doomed Beast", item = "A Whisper", qty = 1 },
    })
    killQuest(9423, "shadowbattleon", {
        { monster = "Doomed Beast", item = "Infested Flesh", qty = 6 },
    })
    killQuest(9424, "shadowbattleon", {
        { monster = "Possessed Armor", item = "Shadow Growth", qty = 6 },
    })
    killQuest(9425, "shadowbattleon", {
        { monster = "Ouro Spawn", item = "Shadow Scale", qty = 6 },
    })
    killQuest(9426, "shadowbattleon", {
        { monster = "Tainted Wraith", item = "Solidified Light", qty = 4 },
    })
    killQuest(9427, "shadowbattleon", {
        { monster = "Mysterious Stranger", item = "Stranger Defeated", qty = 1 },
    })
    print("ShadowBattleon: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
