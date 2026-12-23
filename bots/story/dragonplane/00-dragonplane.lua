--- name: DragonPlane Saga
--- keywords: story, dragonplane, dragon plane, complete, all, x'dir, moganth, udaroth, cellot, zellare, desoloth, etherstorm

-- DragonPlane, the whole storyline in chapter order (quests
-- 1384-1418, chain slot 56): the DragonPlane and Earth Realm,
-- then the member Water, Wind and Fire Realms, and finally
-- Open the DragonGate. Ported from EtherStormWastes in
-- refs/skua-scripts (the DragonPlane, Water, Wind, Fire and
-- Desoloth sections; the Etherstorm war maps and Dragonhame
-- that follow there in Skua are separate questlines).
-- Each chapter skips its own completed quests and runs its
-- predecessors, so rerunning the saga only does the work left,
-- and a chapter can also be run on its own. Non-members do the
-- free DragonPlane part and skip the member realms.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "DragonPlane", module = "bots.story.dragonplane.01-dragonplane" },
    { n = 2, label = "Water Realm", module = "bots.story.dragonplane.02-water" },
    { n = 3, label = "Wind Realm", module = "bots.story.dragonplane.03-wind" },
    { n = 4, label = "Fire Realm", module = "bots.story.dragonplane.04-fire" },
    { n = 5, label = "Open the DragonGate", module = "bots.story.dragonplane.05-desoloth" },
}

local function runAll()
    local ok = true
    for _, chapter in ipairs(CHAPTERS) do
        print("DragonPlane: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        local done = require(chapter.module).main()
        if done == false then ok = false end
    end
    print("DragonPlane: " .. (ok and "complete" or "not complete"))
    return ok
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
