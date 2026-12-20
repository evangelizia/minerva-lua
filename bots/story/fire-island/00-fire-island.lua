--- name: Fire Island
--- keywords: story, fire island, fireisland, embersea, pyrewatch, feverfew, phoenixrise, fireforge, lavarun, brimstone, nightmare, complete, all, tyndarius

-- Fire Island, the whole storyline in chapter order (01-08):
-- Embersea, Pyrewatch, Feverfew, Phoenixrise, Fireforge and
-- Lavarun, then the member branches Brimstone and Nightmare,
-- which skip themselves for non-members. Ported from
-- CoreFireIsland.CompleteFireIsland. Each chapter file skips
-- its own completed quests, so rerunning the saga only does
-- the work left.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Embersea", module = "bots.story.fire-island.01-embersea" },
    { n = 2, label = "Pyrewatch", module = "bots.story.fire-island.02-pyrewatch" },
    { n = 3, label = "Feverfew", module = "bots.story.fire-island.03-feverfew" },
    { n = 4, label = "Phoenixrise", module = "bots.story.fire-island.04-phoenixrise" },
    { n = 5, label = "Fireforge", module = "bots.story.fire-island.05-fireforge" },
    { n = 6, label = "Lavarun", module = "bots.story.fire-island.06-lavarun" },
    { n = 7, label = "Brimstone", module = "bots.story.fire-island.07-brimstone" },
    { n = 8, label = "Nightmare", module = "bots.story.fire-island.08-nightmare" },
}

local function runAll()
    for _, chapter in ipairs(CHAPTERS) do
        print("FireIsland: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("FireIsland: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
