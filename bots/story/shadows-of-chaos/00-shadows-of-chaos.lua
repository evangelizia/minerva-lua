--- name: Shadows of Chaos
--- keywords: story, shadows of chaos, shadow of chaos, complete, all, dual plane, chaos amulet, laguna beach, laguna, shadowoff, brightshadow, bright shadow, brightchaos, bright chaos, brightforest, bright forest, brightforestpast, bright forest past, brightforestextra, xiang, goldun, gravelyn, blight

-- Shadows of Chaos, the whole storyline in chapter order (01-10),
-- ported from CoreSoC.CompleteCoreSoC. Skua runs Shadows of War
-- first, so this runner finishes that saga before chapter 1. Each
-- chapter file skips its own completed quests, so rerunning the
-- saga only does the work left. The chapters chain: a later
-- chapter's first quest stays locked until the previous chapter
-- advances, which is why a chapter alone cannot start on an
-- account that has not done the earlier chapters (Skua's chapter
-- functions call the previous chapter first; here the runner
-- sequences them in order).

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Dual Plane", module = "bots.story.shadows-of-chaos.01-dual-plane" },
    { n = 2, label = "Chaos Amulet", module = "bots.story.shadows-of-chaos.02-chaos-amulet" },
    { n = 3, label = "Laguna Beach", module = "bots.story.shadows-of-chaos.03-laguna-beach" },
    { n = 4, label = "Laguna", module = "bots.story.shadows-of-chaos.04-laguna" },
    { n = 5, label = "ShadowOff", module = "bots.story.shadows-of-chaos.05-shadow-off" },
    { n = 6, label = "BrightShadow", module = "bots.story.shadows-of-chaos.06-bright-shadow" },
    { n = 7, label = "BrightChaos", module = "bots.story.shadows-of-chaos.07-bright-chaos" },
    { n = 8, label = "BrightForest", module = "bots.story.shadows-of-chaos.08-bright-forest" },
    { n = 9, label = "BrightForestPast", module = "bots.story.shadows-of-chaos.09-bright-forest-past" },
    { n = 10, label = "BrightForestExtra", module = "bots.story.shadows-of-chaos.10-bright-forest-extra" },
}

local SHADOWS_OF_WAR = "bots.story.shadows-of-war.00-shadows-of-war"

local function runAll()
    print("ShadowsOfChaos: finishing Shadows of War first")
    require(SHADOWS_OF_WAR).main()
    for _, chapter in ipairs(CHAPTERS) do
        print("ShadowsOfChaos: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("ShadowsOfChaos: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
