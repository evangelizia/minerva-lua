--- name: Glacera
--- keywords: story, glacera, complete, all, frozen tower, frozen ruins, northstar, icewind pass, ice dungeon, karok, cryomancer

-- Glacera, the whole storyline in chapter order (Frozen Tower,
-- Frozen Ruins, Northstar, Icewind Pass, Ice Dungeon), ported
-- from GlaceraStory.DoAll in refs/skua-scripts. Each chapter
-- skips its own completed quests and runs its predecessors, so
-- rerunning the saga only does the work left, and a chapter can
-- also be run on its own. Only Frozen Tower gates the Cryomancer
-- class (its Ice Token dailies share the Frozen Tower chain
-- slot); Skua's DoAll(true) Cryomancer shortcut only returns
-- from FrozenTower there and then runs every chapter anyway, so
-- the Cryomancer acquire calls the Frozen Tower chapter directly
-- instead of this aggregator.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Frozen Tower", module = "bots.story.glacera.01-frozen-tower" },
    { n = 2, label = "Frozen Ruins", module = "bots.story.glacera.02-frozen-ruins" },
    { n = 3, label = "Northstar", module = "bots.story.glacera.03-northstar" },
    { n = 4, label = "Icewind Pass", module = "bots.story.glacera.04-icewind-pass" },
    { n = 5, label = "Ice Dungeon", module = "bots.story.glacera.05-ice-dungeon" },
}

local function runAll()
    local ok = true
    for _, chapter in ipairs(CHAPTERS) do
        print("Glacera: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        local done = require(chapter.module).main()
        if done == false then ok = false end
    end
    print("Glacera: " .. (ok and "complete" or "not complete"))
    return ok
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
