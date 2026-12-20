--- name: Temple Delve
--- keywords: story, temple delve, templedelve, temple siege, templesiege, siegefortress, nulgath, seasonal, birthday, dage the evil, complete, all

-- Temple Delve, the whole Nulgath birthday storyline in Skua's
-- order: Temple Siege first (01), then Temple Delve (02), whose
-- own run calls Siege first the way Skua's Storyline does. Each
-- chapter skips its own completed quests and returns quietly
-- when its seasonal map is not active, so rerunning the saga
-- only does the work left.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Temple Siege", module = "bots.story.temple-delve.01-temple-siege" },
    { n = 2, label = "Temple Delve", module = "bots.story.temple-delve.02-temple-delve" },
}

local function runAll()
    for _, chapter in ipairs(CHAPTERS) do
        print("TempleDelve: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("TempleDelve: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
