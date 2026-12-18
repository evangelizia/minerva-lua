--- name: Brightoak REP
--- keywords: brightoak, rep, reputation, rank

-- Brightoak rank farm, a port of CoreFarms.BrightoakREP: every turn-in is one
-- map pickup in Elfhame, so the round walks to the room, collects the puzzle
-- and hands it straight back. When quest 4667 is still locked, the Brightoak
-- saga runs first, through 4666.

local IS_MAIN = bot.isMain()
local Rep = require("lib.rep")
local Brightoak = require("bots.story.queen-of-monsters.10-brightoak")

local M = {}

local PHASES = {
    { map = "elfhame", quests = {
        { id = 4667, items = {},
          collect = { map = "elfhame", items = {
              { send = 3984, item = 32211, qty = 1 },
          } } },
    } },
}

function M.main(rank)
    local target = rank or 10
    local standing = bot.faction("Brightoak")
    if standing.rank >= target then
        print("Brightoak REP: already rank " .. standing.rank)
        return true
    end
    local q = bot.quest(4667)
    local known, known_err = q.ensureKnown()
    if not known then
        print("Brightoak REP: " .. tostring(known_err))
        return false
    end
    if not q.isUnlocked() then
        local ran, runErr = pcall(Brightoak.unlock)
        if not ran then
            print("Brightoak REP: Brightoak saga did not finish: "
                .. tostring(runErr)
                .. "; finish it till Elfhame, through 4666, then rerun")
            return false
        end
        if not q.isUnlocked() then
            print("Brightoak REP: quest 4667 Unlocking the Guardian's Mouth is still "
                .. "not unlocked after the Brightoak saga; finish it till "
                .. "Elfhame, through 4666, then rerun")
            return false
        end
    end
    return Rep.farm({
        name = "Brightoak REP",
        faction = "Brightoak",
        rank = rank,
        phases = PHASES,
    })
end

if IS_MAIN then
    M.main()
end

return M
