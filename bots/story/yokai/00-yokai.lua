--- name: Yokai Story
--- keywords: story, yokai, complete, all, shogun war, shogunwar, shinrin grove, shinringrove, green shell, greenshell, shadowfortress, shadow fortress, heiwa valley, jaaku, shogun of shadows, ai no miko

-- Yokai, the whole storyline in chapter order (01-03): ShogunWar,
-- ShinrinGrove and Shadowfortress, ported from Story/Yokai.cs.
-- Each chapter file skips its own completed quests, so rerunning
-- it only does the work left. The chapters chain on slot 277
-- (ShogunWar and ShinrinGrove, running into Heiwa Valley) and
-- slot 278 (Shadow Fortress): a later chapter's first quest stays
-- locked until the previous chapter's slot advances, which is why
-- Shadowfortress alone cannot start on an account that has not
-- done the earlier chapters (Skua's Yokai.Quests() calls all
-- three chapter functions in this order).

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "ShogunWar", module = "bots.story.yokai.01-shogun-war" },
    { n = 2, label = "ShinrinGrove", module = "bots.story.yokai.02-shinrin-grove" },
    { n = 3, label = "Shadowfortress", module = "bots.story.yokai.03-shadowfortress" },
}

local function runAll()
    for _, chapter in ipairs(CHAPTERS) do
        print("Yokai: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        if require(chapter.module).main() == false then
            print("Yokai: not complete")
            return false
        end
    end
    print("Yokai: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
