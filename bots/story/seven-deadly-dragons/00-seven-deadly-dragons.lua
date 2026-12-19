--- name: Seven Deadly Dragons
--- keywords: story, seven deadly dragons, 7dd, complete, all, gluttony, pride, greed, sloth, lust, envy, wrath, dragoncrown, maloth, dragonbone, hazmat suit

-- Seven Deadly Dragons, the whole storyline in chapter order
-- (01-07), ported from Core7DD.Complete7DD. Each chapter file
-- skips its own completed quests, so rerunning the saga only
-- does the work left. The chapters run separate chain slots, so
-- a chapter can also be run on its own. Hatch the Egg (the
-- Mysterious Egg extra) is not part of Complete7DD and lives in
-- bots/items/mysterious-egg.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Gluttony", module = "bots.story.seven-deadly-dragons.01-gluttony" },
    { n = 2, label = "Pride", module = "bots.story.seven-deadly-dragons.02-pride" },
    { n = 3, label = "Greed", module = "bots.story.seven-deadly-dragons.03-greed" },
    { n = 4, label = "Sloth", module = "bots.story.seven-deadly-dragons.04-sloth" },
    { n = 5, label = "Lust", module = "bots.story.seven-deadly-dragons.05-lust" },
    { n = 6, label = "Envy", module = "bots.story.seven-deadly-dragons.06-envy" },
    { n = 7, label = "Wrath", module = "bots.story.seven-deadly-dragons.07-wrath" },
}

local function runAll()
    for _, chapter in ipairs(CHAPTERS) do
        print("SevenDeadlyDragons: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("SevenDeadlyDragons: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
