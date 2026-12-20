--- name: Hollowborn Saga
--- keywords: story, hollowborn, hollowborn saga, complete, all, trygve, neo fortress, shadowslayer d, shadowrealm, neo tower, dawn sanctum, gramiel

-- Hollowborn Saga, the whole storyline in Skua's DoAll order (01-06):
-- Trygve, Neo Fortress, Shadowslayer D, Shadowrealm, Neo Tower and
-- Dawn Sanctum, ported from CoreHollowbornStory.DoAll. Each chapter
-- skips its own completed quests, so rerunning the saga only does
-- the work left.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Trygve", module = "bots.story.hollowborn.01-trygve" },
    { n = 2, label = "Neo Fortress", module = "bots.story.hollowborn.02-neo-fortress" },
    { n = 3, label = "Shadowslayer D", module = "bots.story.hollowborn.03-shadowslayer-d" },
    { n = 4, label = "Shadowrealm", module = "bots.story.hollowborn.04-shadowrealm" },
    { n = 5, label = "Neo Tower", module = "bots.story.hollowborn.05-neo-tower" },
    { n = 6, label = "Dawn Sanctum", module = "bots.story.hollowborn.06-dawn-sanctum" },
}

local function runAll()
    for _, chapter in ipairs(CHAPTERS) do
        print("HollowbornSaga: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("HollowbornSaga: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
