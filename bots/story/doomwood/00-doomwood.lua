--- name: Doomwood
--- keywords: story, doomwood, complete, all, doomwood part 1, doomwood part 2, doomwood part 3, doomwood forest, necrotower, necro u, temple of the light, mad scientist lab, necropolis, necrodungeon, necrocavern, thorngarde, stonewood, techdungeon, techfortress, aqw zombies

-- Doomwood, the whole storyline in order (Part 1, Part 2,
-- Part 3, then AQW Zombies), ported from
-- CoreDoomwood.CompleteDoomwood. Each part file skips its own
-- completed quests, so rerunning the saga only does the work
-- left.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Doomwood Part 1", module = "bots.story.doomwood.doomwood-part-1" },
    { n = 2, label = "Doomwood Part 2", module = "bots.story.doomwood.doomwood-part-2" },
    { n = 3, label = "Doomwood Part 3", module = "bots.story.doomwood.doomwood-part-3" },
    { n = 4, label = "AQW Zombies", module = "bots.story.doomwood.aqw-zombies" },
}

local function runAll()
    local ok = true
    for _, chapter in ipairs(CHAPTERS) do
        print("Doomwood: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        local done = require(chapter.module).main()
        if done == false then ok = false end
    end
    print("Doomwood: " .. (ok and "complete" or "not complete"))
    return ok
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
