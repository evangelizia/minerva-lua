--- name: 13 Lords of Chaos
--- keywords: story, chaos, 13 lords of chaos, complete, all, prologue, escherion, vath, kitsune, wolfwing, kimberly, ledgermayne, tibicenas, khasaanda, troll, horc, iadoa, lionfang, xiang, alteon, drakath

-- 13 Lords of Chaos, the whole storyline in chapter order
-- (Prologue, then 01-13), plus the Khasaanda Troll side that
-- Skua's Complete13LOC(withExtras) runs after the main chain.
-- Each chapter file skips its own completed quests, so rerunning
-- the saga only does the work left. Ported from
-- Core13LoC.Complete13LOC; the falcontower Extra chain is still
-- not ported.

local IS_MAIN = bot.isMain()

local M = {}

local CHAPTERS = {
    { n = 0, label = "Prologue", module = "bots.story.chaos-lords.00-prologue" },
    { n = 1, label = "Escherion", module = "bots.story.chaos-lords.01-escherion" },
    { n = 2, label = "Vath", module = "bots.story.chaos-lords.02-vath" },
    { n = 3, label = "Kitsune", module = "bots.story.chaos-lords.03-kitsune" },
    { n = 4, label = "Wolfwing", module = "bots.story.chaos-lords.04-wolfwing" },
    { n = 5, label = "Kimberly", module = "bots.story.chaos-lords.05-kimberly" },
    { n = 6, label = "Ledgermayne", module = "bots.story.chaos-lords.06-ledgermayne" },
    { n = 7, label = "Tibicenas", module = "bots.story.chaos-lords.07-tibicenas" },
    { n = 8, label = "Khasaanda", module = "bots.story.chaos-lords.08-khasaanda" },
    { n = 9, label = "Iadoa", module = "bots.story.chaos-lords.09-iadoa" },
    { n = 10, label = "Lionfang", module = "bots.story.chaos-lords.10-lionfang" },
    { n = 11, label = "Xiang", module = "bots.story.chaos-lords.11-xiang" },
    { n = 12, label = "Alteon", module = "bots.story.chaos-lords.12-alteon" },
    { n = 13, label = "Drakath", module = "bots.story.chaos-lords.13-drakath" },
}

local EXTRAS = {
    { label = "Khasaanda (Troll)", module = "bots.story.chaos-lords.08-khasaanda-troll" },
}

local function runAll()
    for _, chapter in ipairs(CHAPTERS) do
        print("ChaosLords: chapter " .. chapter.n .. "/13"
            .. " " .. chapter.label)
        require(chapter.module).main()
    end
    for _, extra in ipairs(EXTRAS) do
        print("ChaosLords: extra " .. extra.label)
        require(extra.module).main()
    end
    print("ChaosLords: complete")
    return true
end

function M.main()
    return runAll()
end

if IS_MAIN then
    M.main()
end

return M
