--- name: Shadow Duat
--- keywords: story, shadow of doom, shadow duat, shadowduat, umbral sphinx, dryden

-- Shadow Duat, ported from CoreShadowofDoom.ShadowDuat.
-- Quests 9938 and 9940-9943 (chain slot 525) in the Shadow
-- Duat, after Lotus Tomb. Quest 9939 (Mega Shadow Duat
-- Medal) is the parallel farming medal Skua does not run.
-- Fights with the equipped class; Skua's Solo swaps are not
-- ported, so bring a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local LotusTomb = require("bots.story.shadow-of-doom.03-lotus-tomb")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ShadowDuat: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function run()
    if completedBefore(9943) then
        print("ShadowDuat: already complete")
        return
    end

    LotusTomb.main()

    killQuest(9938, "shadowduat", {
        { monster = "Umbral Serpent", item = "Shadow Duat Medal", qty = 5 },
    })
    killQuest(9940, "shadowduat", {
        { monster = "Umbral Sphinx", item = "Umbral Wing", qty = 6 },
    })
    killQuest(9941, "shadowduat", {
        { monster = "Royal Umbral Guard", item = "Umbral Helm", qty = 6 },
    })
    killQuest(9942, "shadowduat", {
        { monster = "Apophis Chantress", item = "Chantress' Veil", qty = 1 },
    })
    killQuest(9943, "shadowduat", {
        { monster = "DoomKnight Dryden", item = "Clarent's Eye", qty = 1 },
    })
    print("ShadowDuat: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
