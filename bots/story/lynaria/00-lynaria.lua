--- name: Lynaria's Saga
--- keywords: story, lynaria, saga, complete, all, bocklin grove, bocklin castle, bocklin sanctum, victoria alteon

-- Lynaria's Saga, the whole storyline in chapter order (01-03):
-- Bocklin Grove, Bocklin Castle and Bocklin Sanctum. Each
-- chapter file skips its own completed quests, so rerunning
-- the saga only does the work left.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Bocklin Grove", module = "bots.story.lynaria.01-bocklin-grove" },
    { n = 2, label = "Bocklin Castle", module = "bots.story.lynaria.02-bocklin-castle" },
    { n = 3, label = "Bocklin Sanctum", module = "bots.story.lynaria.03-bocklin-sanctum" },
}

local function runAll()
    for _, chapter in ipairs(CHAPTERS) do
        print("Lynaria: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("Lynaria: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
