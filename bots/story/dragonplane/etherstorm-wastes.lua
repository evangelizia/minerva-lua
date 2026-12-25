--- name: Etherstorm Wastes Saga
--- keywords: story, etherstorm wastes, etherstorm saga, firestorm, airstorm, waterstorm, earthstorm, dragonhame, dragonheart, ssikari, arradia, desolich

-- Etherstorm Wastes, the saga that follows the DragonPlane
-- storyline in Skua's EtherStormWastes (refs/skua-scripts):
-- the four storm maps (quests 1532-1639, chain slot 61), then
-- Dragonhame and the DragonHeart finale (quests 3497-3535,
-- chain slot 160). All free quests. The DragonPlane and
-- member-realm chapters (1384-1418) are the separate
-- DragonPlane Saga script; these chains run independently of
-- that slot. Each chapter skips its own completed quests and
-- runs its predecessors, so rerunning only does the work
-- left, and a chapter can also be run on its own.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "FireStorm", module = "bots.story.dragonplane.06-firestorm" },
    { n = 2, label = "AirStorm", module = "bots.story.dragonplane.07-airstorm" },
    { n = 3, label = "WaterStorm", module = "bots.story.dragonplane.08-waterstorm" },
    { n = 4, label = "EarthStorm", module = "bots.story.dragonplane.09-earthstorm" },
    { n = 5, label = "Dragonhame", module = "bots.story.dragonplane.10-dragonhame" },
    { n = 6, label = "DragonHeart", module = "bots.story.dragonplane.11-dragonheart" },
}

local function runAll()
    local ok = true
    for _, chapter in ipairs(CHAPTERS) do
        print("EtherstormWastes: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        local done = require(chapter.module).main()
        if done == false then ok = false end
    end
    print("EtherstormWastes: " .. (ok and "complete" or "not complete"))
    return ok
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
