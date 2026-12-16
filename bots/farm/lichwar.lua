--- name: Lich War XP + Gold
--- keywords: lich, lichwar, lich war, grimskull, noxus, gold, xp, exp, experience, farm, max, 100, level, leveling, member

-- Lich War XP and gold farm: a port of LichwarGoldXP's farm loop without the
-- army sync. Members only: joins lichwar r6 Left with the repeatable medal
-- quests 10282 and 10283 accepted, kills war enemies and turns the medals in
-- whenever ready. Fights with the equipped class; boosts are not used. Stops
-- at the level or gold target; a level 100 account skips the level goal and
-- farms gold only.

local IS_MAIN = bot.isMain()

local M = {}
local Farm = require("lib.farm")

local CONFIG = {
    label = "Lich War",
    quests = { 10282, 10283 },
    map = "lichwar",
    cell = "r6",
    pad = "Left",
    drops = { "Grimskull's Favor" },
    no_quest_error = "no Lich War medal quest is unlocked",
}

function M.farm(levelTarget, goldTarget)
    if not engine.player.upgraded then
        print("Lich War: members only")
        return false
    end
    return Farm.run(CONFIG, levelTarget, goldTarget)
end

M.main = M.farm

if IS_MAIN then
    M.main()
end

return M
