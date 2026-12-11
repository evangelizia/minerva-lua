--- name: Vampire REP
--- keywords: vampire, rep, reputation, safiria, twisted paw

local IS_MAIN = bot.isMain()

local M = {}

local function main()
    if bot.faction("Vampire").rank >= 10 then
        print("Vampire REP: already rank 10")
        return true
    end

    local q = bot.quest(522)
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

    bot.travel("safiria")
    bot.checkpoint()

    while bot.faction("Vampire").rank < 10 do
        local accepted, accept_err = q.accept()
        if not accepted then
            print("Vampire REP: accept failed: " .. tostring(accept_err))
            return false
        end
        local hunted, hunt_err = bot.hunt("Twisted Paw's Head", 1,
            { monster = "Twisted Paw", map = "safiria", absolute = true })
        if not hunted then
            print("Vampire REP: hunt failed: " .. tostring(hunt_err))
            return false
        end
        local turned, turn_err = q.turnIn()
        if not turned then
            print("Vampire REP: turn in failed: " .. tostring(turn_err))
            return false
        end
        local standing = bot.faction("Vampire")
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
