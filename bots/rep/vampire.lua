--- name: Vampire REP
--- keywords: vampire, rep, reputation, safiria, twisted paw

-- Vampire REP to rank 10: repeat quest 522 "Twisted Paw" in safiria.
-- Quest 522 unlocks near the end of the 13th Lord of Chaos saga, so run that
-- story first if accept() refuses. Twisted Paw is a solo monster: equip a
-- solo class before starting. The head is a temporary quest item granted on
-- the kill while the quest is accepted.

local IS_MAIN = bot.isMain()

local M = {}

local FACTION = "Vampire"
local QUEST = 522
local MAP = "safiria"
local MONSTER = "Twisted Paw"
local DROP = "Twisted Paw's Head"
local OLD_MOON = 2948
local TARGET_RANK = 10

-- Old Moon is the only reward worth picking when the turn-in offers a
-- choice; a turn-in with no choice needed takes none.
local function turn_in(q)
    local data = q.data()
    local choices = data and data.reward_items and data.reward_items.itemsC or nil
    if choices and #choices > 0 then
        for _, row in ipairs(choices) do
            if row.item_id == OLD_MOON then return q.turnIn(row.item_id) end
        end
        return q.turnIn(choices[1].item_id)
    end
    return q.turnIn()
end

local function main()
    if bot.faction(FACTION).rank >= TARGET_RANK then
        print("Vampire REP: already rank 10")
        return true
    end

    local q = bot.quest(QUEST)
    local known, known_err = q.ensureKnown()
    if not known then
        print("Vampire REP: " .. tostring(known_err))
        return false
    end
    if not q.isUnlocked() then
        print("Vampire REP: quest 522 Twisted Paw is not unlocked yet;"
            .. " finish the 13th Lord of Chaos saga up to it first")
        return false
    end

    bot.travel(MAP)
    bot.checkpoint()

    while bot.faction(FACTION).rank < TARGET_RANK do
        local accepted, accept_err = q.accept()
        if not accepted then
            print("Vampire REP: accept failed: " .. tostring(accept_err))
            return false
        end
        local hunted, hunt_err = bot.hunt(DROP, 1, { monster = MONSTER, map = MAP })
        if not hunted then
            print("Vampire REP: hunt failed: " .. tostring(hunt_err))
            return false
        end
        local turned, turn_err = turn_in(q)
        if not turned then
            print("Vampire REP: turn in failed: " .. tostring(turn_err))
            return false
        end
        local standing = bot.faction(FACTION)
        print("Vampire REP rank " .. standing.rank .. ", rep " .. standing.rep
            .. ", " .. standing.remaining .. " to next")
    end

    print("Vampire REP: rank 10 reached")
    return true
end

M.main = main

if IS_MAIN then
    main()
end

return M
