--- name: Seven Circles War XP + Gold
--- keywords: seven, 7, circles, war, gold, xp, exp, experience, farm, max, 100, level, leveling, legion

-- Seven Circles War XP and gold farm: a port of SevenCirclesWarXP+Gold.cs and
-- CoreFarms.SevenCirclesWar. Completes the story through quest 7985, then
-- fights in sevencircleswar r9 Left with quests 7980, 7981 and 7985 accepted,
-- turning them in whenever ready. Fights with the equipped class; XP and gold
-- boosts are not used. Stops at the level or gold target; a level 100 account
-- skips the level goal and farms gold only.

local IS_MAIN = bot.isMain()

local M = {}

local Farm = require("lib.farm")
local Story = require("bots.story.legion.seven-circles-war")

local CONFIG = {
    label = "Seven Circles War",
    quests = { 7980, 7981, 7985 },
    map = "sevencircleswar",
    cell = "r9",
    pad = "Left",
    drops = { "Souls of Heresy", "Essence of Violence" },
    require_unlocked = true,
    before = function()
        if not Story.circlesWar({ through = 7985 }) then
            return false, "story did not complete"
        end
        return true
    end,
}

function M.farm(levelTarget, goldTarget)
    return Farm.run(CONFIG, levelTarget, goldTarget)
end

M.main = M.farm

if IS_MAIN then
    M.main()
end

return M
