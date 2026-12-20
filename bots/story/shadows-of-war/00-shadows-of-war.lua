--- name: Shadows of War
--- keywords: story, shadows of war, complete, all, shadow war, shadowlord keep, timestream, granite cove, blacksea keep, junkhoard, junkheap, shadowgrove, aozora hills, ghost nexus, shadowsong, dark ally, dark alliance, inner shadows, tyndarius, ruined crown, timekeep, timestream war, dead lines, shadowflame, mana cradle, malgor, mainyu

-- Shadows of War, the whole storyline in chapter order (01-21).
-- Each chapter file skips its own completed quests, so rerunning
-- the saga only does the work left. The chapters chain: a later
-- chapter's first quest stays locked until the previous chapter's
-- slot advances, which is why Mana Cradle alone cannot start on
-- an account that has not done the earlier chapters (Skua's
-- chapter functions call the previous chapter first).

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 1, label = "Shadow War", module = "bots.story.shadows-of-war.01-shadow-war" },
    { n = 2, label = "Shadowlord Keep", module = "bots.story.shadows-of-war.02-shadowlord-keep" },
    { n = 3, label = "Timestream", module = "bots.story.shadows-of-war.03-timestream" },
    { n = 4, label = "Granite Cove", module = "bots.story.shadows-of-war.04-granite-cove" },
    { n = 5, label = "Blacksea Keep", module = "bots.story.shadows-of-war.05-blacksea-keep" },
    { n = 6, label = "Junkhoard", module = "bots.story.shadows-of-war.06-junkhoard" },
    { n = 7, label = "Junkheap", module = "bots.story.shadows-of-war.07-junkheap" },
    { n = 8, label = "Shadowgrove", module = "bots.story.shadows-of-war.08-shadowgrove" },
    { n = 9, label = "Aozora Hills", module = "bots.story.shadows-of-war.09-aozora-hills" },
    { n = 10, label = "Ghost Nexus", module = "bots.story.shadows-of-war.10-ghost-nexus" },
    { n = 11, label = "Shadowsong", module = "bots.story.shadows-of-war.11-shadowsong" },
    { n = 12, label = "Dark Ally", module = "bots.story.shadows-of-war.12-dark-ally" },
    { n = 13, label = "Dark Alliance", module = "bots.story.shadows-of-war.13-dark-alliance" },
    { n = 14, label = "Inner Shadows", module = "bots.story.shadows-of-war.14-inner-shadows" },
    { n = 15, label = "Tyndarius", module = "bots.story.shadows-of-war.15-tyndarius" },
    { n = 16, label = "Ruined Crown", module = "bots.story.shadows-of-war.16-ruined-crown" },
    { n = 17, label = "Timekeep", module = "bots.story.shadows-of-war.17-timekeep" },
    { n = 18, label = "Timestream War", module = "bots.story.shadows-of-war.18-timestream-war" },
    { n = 19, label = "Dead Lines", module = "bots.story.shadows-of-war.19-dead-lines" },
    { n = 20, label = "ShadowFlame", module = "bots.story.shadows-of-war.20-shadowflame" },
    { n = 21, label = "ManaCradle", module = "bots.story.shadows-of-war.21-mana-cradle" },
}

local function runThrough(n)
    for _, chapter in ipairs(CHAPTERS) do
        if chapter.n > n then break end
        print("ShadowsOfWar: chapter " .. chapter.n .. "/" .. #CHAPTERS
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("ShadowsOfWar: complete through chapter " .. n)
    return true
end

-- Runs chapters 1..n (completed quests skip), the shape Skua's
-- chapter functions use when a later shop or farm needs the
-- story up to its own chapter first.
function M.through(n)
    return runThrough(n or #CHAPTERS)
end

function M.main()
    return runThrough(#CHAPTERS)
end

if IS_MAIN then
    M.main()
end

return M
