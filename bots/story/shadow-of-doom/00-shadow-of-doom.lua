--- name: Shadow of Doom
--- keywords: story, shadow of doom, complete, all, shadow battleon, camlan, lotus tomb, shadow duat, hidden duat

-- Shadow of Doom, the whole saga in chapter order (01-05):
-- Shadow Battleon, Camlan, Lotus Tomb, Shadow Duat and
-- Hidden Duat, ported from CoreShadowofDoom.DoAll. Each
-- chapter file skips its own completed quests, so rerunning
-- the saga only does the work left. opts.returnEarly stops
-- Camlan after 9442 (Skua's ReturnEarly path, also what the
-- Lotus Tomb chapter runs internally).

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Shadow Battleon", module = "bots.story.shadow-of-doom.01-shadow-battleon" },
    { n = 2, label = "Camlan", module = "bots.story.shadow-of-doom.02-camlan" },
    { n = 3, label = "Lotus Tomb", module = "bots.story.shadow-of-doom.03-lotus-tomb" },
    { n = 4, label = "Shadow Duat", module = "bots.story.shadow-of-doom.04-shadow-duat" },
    { n = 5, label = "Hidden Duat", module = "bots.story.shadow-of-doom.05-hidden-duat" },
}

local function runAll(returnEarly)
    for _, chapter in ipairs(CHAPTERS) do
        print("ShadowOfDoom: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        if chapter.n == 2 and returnEarly then
            require(chapter.module).main({ returnEarly = true })
        else
            require(chapter.module).main()
        end
    end
    print("ShadowOfDoom: complete")
    return true
end

function M.main(opts)
    opts = opts or {}
    return runAll(opts.returnEarly)
end

if IS_MAIN then
    M.main()
end

return M
