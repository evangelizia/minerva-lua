--- name: Age of Ruin
--- keywords: story, age of ruin, complete, full story, cold thunder, king's echo
--- select[End at]: Full story, Through Cold Thunder

-- Age of Ruin, the whole saga in chapter order (01-25). The End at
-- select picks where the run stops: Full story runs every chapter
-- through Forge Citrinitas; Through Cold Thunder stops after
-- chapter 16 (Cold Thunder, quest 9851), the King's Echo
-- checkpoint. Each chapter file skips its own completed quests,
-- so rerunning the saga only does the work left. M.main(opts)
-- takes opts.through (last chapter number to run) for other
-- scripts; the select is the entry-run default.

local IS_MAIN = bot.isMain()

local M = {}

local COLD_THUNDER_CHAPTER = 16
local FULL_STORY_CHAPTER = 25

local CHAPTERS = {
    { n = 1, label = "Termina Temple", module = "bots.story.age-of-ruin.01-termina-temple" },
    { n = 2, label = "Ashray Village", module = "bots.story.age-of-ruin.02-ashray-village" },
    { n = 3, label = "Sunlight Zone", module = "bots.story.age-of-ruin.03-sunlight-zone" },
    { n = 4, label = "Twilight Zone", module = "bots.story.age-of-ruin.04-twilight-zone" },
    { n = 5, label = "Yulgar Aria", module = "bots.story.age-of-ruin.05-yulgar-aria" },
    { n = 6, label = "Midnight Zone", module = "bots.story.age-of-ruin.06-midnight-zone" },
    { n = 7, label = "Abyssal Zone", module = "bots.story.age-of-ruin.07-abyssal-zone" },
    { n = 8, label = "Deep Water", module = "bots.story.age-of-ruin.08-deep-water" },
    { n = 9, label = "Sea Voice", module = "bots.story.age-of-ruin.09-sea-voice" },
    { n = 10, label = "Balemorale", module = "bots.story.age-of-ruin.10-balemorale" },
    { n = 11, label = "Castle Eblana", module = "bots.story.age-of-ruin.11-castle-eblana" },
    { n = 12, label = "Loughshine", module = "bots.story.age-of-ruin.12-loughshine" },
    { n = 13, label = "Naoise Grave", module = "bots.story.age-of-ruin.13-naoise-grave" },
    { n = 14, label = "Lia Tara Hill", module = "bots.story.age-of-ruin.14-lia-tara-hill" },
    { n = 15, label = "Castle Gaheris", module = "bots.story.age-of-ruin.15-castle-gaheris" },
    { n = 16, label = "Cold Thunder", module = "bots.story.age-of-ruin.16-cold-thunder" },
    { n = 17, label = "Thelima City", module = "bots.story.age-of-ruin.17-thelima-city" },
    { n = 18, label = "Mount Maleno", module = "bots.story.age-of-ruin.18-mount-maleno" },
    { n = 19, label = "Sanctuary Aiwass", module = "bots.story.age-of-ruin.19-sanctuary-aiwass" },
    { n = 20, label = "Forge Albedo", module = "bots.story.age-of-ruin.20-forge-albedo" },
    { n = 21, label = "Fort Luma", module = "bots.story.age-of-ruin.21-fort-luma" },
    { n = 22, label = "WarWick Forest", module = "bots.story.age-of-ruin.22-warwick-forest" },
    { n = 23, label = "Magnum Opus", module = "bots.story.age-of-ruin.23-magnum-opus" },
    { n = 24, label = "Rubedo Peak", module = "bots.story.age-of-ruin.24-rubedo-peak" },
    { n = 25, label = "Forge Citrinitas", module = "bots.story.age-of-ruin.25-forge-citrinitas" },
}

local function chapterByNumber(number)
    for _, chapter in ipairs(CHAPTERS) do
        if chapter.n == number then return chapter end
    end
    return nil
end

local function runThrough(through)
    local last = chapterByNumber(through)
    if not last then
        print("Age of Ruin: no chapter " .. tostring(through))
        return false
    end
    print("Age of Ruin: running chapters 1-" .. through
        .. " through quest of " .. last.label)
    for _, chapter in ipairs(CHAPTERS) do
        if chapter.n > through then break end
        print("Age of Ruin: chapter " .. chapter.n .. "/" .. FULL_STORY_CHAPTER
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    print("Age of Ruin: complete through chapter " .. through .. " (" .. last.label .. ")")
    return true
end

-- Runs the saga through Cold Thunder (chapter 16), the King's Echo
-- checkpoint, skipping every chapter and quest already done.
function M.throughColdThunder()
    return runThrough(COLD_THUNDER_CHAPTER)
end

-- Runs the full saga through Forge Citrinitas (chapter 25).
function M.fullStory()
    return runThrough(FULL_STORY_CHAPTER)
end

-- opts.through ends the run at that chapter number (default: the
-- full story, or the End at input when run as the entry script).
function M.main(opts)
    opts = opts or {}
    local through = opts.through
    if through == nil and MINERVA.inputs["End at"] == "Through Cold Thunder" then
        through = COLD_THUNDER_CHAPTER
    end
    return runThrough(through or FULL_STORY_CHAPTER)
end

if IS_MAIN then
    M.main()
end

return M
