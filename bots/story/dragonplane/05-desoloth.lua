--- name: Open the DragonGate
--- keywords: story, dragonplane, desoloth, open the dragongate, dragon gate, x'dir

-- Open the DragonGate, ported from EtherStormWastes.Desoloth
-- in refs/skua-scripts: quest 1418 (chain slot 56, value 35)
-- in desoloth, freeing Desoloth. Skua gates this chapter on
-- membership, but the quest and the map are free now; reaching
-- it still takes the member chain slot at 34 (1417), so this
-- chapter runs the Fire Realm first and then stops short when
-- that slot never opened instead of trying to accept.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Fire = require("bots.story.dragonplane.04-fire")

local QUESTS = {
    { id = 1418, steps = {
        { map = "desoloth", monster = "Desoloth",
            item = "Desoloth Freed!", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1418)) then
        print("Desoloth: already complete")
        return true
    end
    if not Fire.main() then
        print("Desoloth: not complete")
        return false
    end
    if not Shared.chainCompleted(bot.quest(1417)) then
        print("Desoloth: quest 1417 not complete, keeping 1418 locked")
        print("Desoloth: not complete")
        return false
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("Desoloth: " .. tostring(err))
            print("Desoloth: not complete")
            return false
        end
    end
    print("Desoloth: complete")
    return true
end

M.desoloth = M.main

if IS_MAIN then
    M.main()
end

return M
