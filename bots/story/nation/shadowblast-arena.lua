--- name: ShadowBlast Arena
--- keywords: shadowblast arena, shadowblast, story, nation, shadowscythe, gravelyn, emblem of gravelyn

-- ShadowBlast Arena, ported from Story/Nation/ShadowBlastArena.cs
-- (StoryLineP1): quests 4733-4736 in shadowblast, the four
-- Shadowscythe rounds against the Legion and Nation champions,
-- ending with the Round 4 Medal. The quests are unslotted and
-- each turn-in consumes the previous round's medal, so the
-- segment gate is owning the Round 4 Medal, the way Skua checks
-- the inventory; a rerun that stops mid-chain redoes the rounds
-- it already turned in. Items and quantities come from the quest
-- definitions. The Emblem of Gravelyn and Diamond Token of Dage
-- farms in the same Skua file are nation materials (Diamond
-- Token of Dage is farmed by bots/farm/legion/legion-token), not story.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local FINAL_MEDAL = "Shadowscythe Round 4 Medal"

local QUESTS = {
    { id = 4733, steps = {
        { map = "shadowblast", monster = "Legion Airstrike",
            item = "Legion Rookie Defeated", qty = 5 },
        { map = "shadowblast", monster = "CaesarIsTheDark",
            item = "Nation Rookie Defeated", qty = 5 },
    } },
    { id = 4734, steps = {
        { map = "shadowblast", monster = "Legion Fenrir",
            item = "Legion Veteran Defeated", qty = 7 },
        { map = "shadowblast", monster = "Carnage",
            item = "Nation Veteran Defeated", qty = 7 },
    } },
    { id = 4735, steps = {
        { map = "shadowblast", monster = "Legion Cannon",
            item = "Legion Elite Defeated", qty = 10 },
        { map = "shadowblast", monster = "Minotaurofwar",
            item = "Nation Elite Defeated", qty = 10 },
    } },
    { id = 4736, steps = {
        { map = "shadowblast", monster = "Shadow Destroyer",
            item = "Shadowscythe Destroyer Vanquished", qty = 1 },
    } },
}

function M.main()
    if bot.inventory.owns(FINAL_MEDAL) then
        print("ShadowBlastArena: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("ShadowBlastArena: " .. tostring(err))
            print("ShadowBlastArena: not complete")
            return false
        end
    end
    print("ShadowBlastArena: complete")
    return true
end

M.shadowblastArena = M.main

if IS_MAIN then
    M.main()
end

return M
