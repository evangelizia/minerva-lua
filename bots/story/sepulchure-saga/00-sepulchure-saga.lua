--- name: Sepulchure Saga
--- keywords: story, sepulchure saga, sepulchure, complete, all, alden, lynaria, scarsgarde, shadowfall

-- Sepulchure Saga, the whole storyline in chapter order
-- (01-04): Alden, Lynaria, Sepulchure's Rise and Shadowfall's
-- Rise, ported from CoreSepulchure.CompleteSS. Each chapter
-- file skips its own completed quests, so rerunning the saga
-- only does the work left.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Alden", module = "bots.story.sepulchure-saga.01-alden" },
    { n = 2, label = "Lynaria", module = "bots.story.sepulchure-saga.02-lynaria" },
    { n = 3, label = "Sepulchure's Rise", module = "bots.story.sepulchure-saga.03-sepulchures-rise" },
    { n = 4, label = "Shadowfall's Rise", module = "bots.story.sepulchure-saga.04-shadowfall-rise" },
}

local function runAll()
    for _, chapter in ipairs(CHAPTERS) do
        print("SepulchureSaga: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("SepulchureSaga: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
