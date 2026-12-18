--- name: Elegy of Madness
--- keywords: story, elegy of madness, darkon, astravia, complete, all, eridani

-- Elegy of Madness, the whole saga in chapter order (01-10):
-- Darkon's Garden, Eridani, Astravia, Astravia Castle, Astravia
-- Judgement, Eridani Past, Astravia Past, First Observatory,
-- Genesis Garden and The World. Ported from CoreAstravia
-- (CompleteCoreAstravia) plus DarkonGarden from the same refs
-- folder; CompleteCoreAstravia does not call DarkonGarden, so
-- chapters 02-10 are the Skua storyline proper and 01 is the
-- separate Garden prelude listed with it on the wiki. Each
-- chapter file skips its own completed quests, so rerunning
-- the saga only does the work left.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Darkon's Garden", module = "bots.story.elegy-of-madness.01-darkon-garden" },
    { n = 2, label = "Eridani", module = "bots.story.elegy-of-madness.02-eridani" },
    { n = 3, label = "Astravia", module = "bots.story.elegy-of-madness.03-astravia" },
    { n = 4, label = "Astravia Castle", module = "bots.story.elegy-of-madness.04-astravia-castle" },
    { n = 5, label = "Astravia Judgement", module = "bots.story.elegy-of-madness.05-astravia-judgement" },
    { n = 6, label = "Eridani Past", module = "bots.story.elegy-of-madness.06-eridani-past" },
    { n = 7, label = "Astravia Past", module = "bots.story.elegy-of-madness.07-astravia-past" },
    { n = 8, label = "First Observatory", module = "bots.story.elegy-of-madness.08-first-observatory" },
    { n = 9, label = "Genesis Garden", module = "bots.story.elegy-of-madness.09-genesis-garden" },
    { n = 10, label = "The World", module = "bots.story.elegy-of-madness.10-the-world" },
}

local function runAll()
    for _, chapter in ipairs(CHAPTERS) do
        print("ElegyOfMadness: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("ElegyOfMadness: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
