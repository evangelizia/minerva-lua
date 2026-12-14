-- Shared rank farm for bots/rep/*. A plan is a list of phases, each one a
-- quest, the map it is farmed in and the items it asks for. The last phase
-- whose quest is unlocked is the one used, so a higher quest the account has
-- not opened yet is skipped without the script tracking ranks itself; order
-- the list low reward first and put a member-only phase last so an upgraded
-- account prefers it.
--
-- A phase: { quest, map, items = { { item, qty, monster } }, member }
-- `monster` is optional and pins the dropper; `member = true` marks a phase
-- for upgraded accounts only.

local M = {}

local function unlocked(q)
    local known = q.ensureKnown()
    if not known then return false end
    return q.isUnlocked()
end

local function pick(phases)
    local upgraded = engine.player.upgraded and true or false
    for i = #phases, 1, -1 do
        local phase = phases[i]
        if (not phase.member or upgraded) and unlocked(bot.quest(phase.quest)) then
            return phase
        end
    end
end

-- One accept, hunt, turn-in round. Answers true, or false and a reason.
local function round(label, phase, faction)
    local q = bot.quest(phase.quest)
    local accepted, accept_err = q.accept()
    if not accepted then return false, accept_err end
    for _, need in ipairs(phase.items) do
        local hunted, hunt_err = bot.hunt(need[1], need[2],
            { map = phase.map, monster = need[3] })
        if not hunted then return false, hunt_err end
    end
    local turned, turn_err = q.turnIn()
    if not turned then return false, turn_err end
    local standing = bot.faction(faction)
    print(label .. ": rank " .. standing.rank .. ", rep " .. standing.rep
        .. ", " .. standing.remaining .. " to next")
    return true
end

-- Farms `faction` to `rank` (10 unless given). opts: name (label), faction,
-- rank, alignment (the quest slot 41 value to set first), phases.
function M.farm(opts)
    local faction = opts.faction
    local target = opts.rank or 10
    local standing = bot.faction(faction)
    if standing.rank >= target then
        print(opts.name .. ": already rank " .. standing.rank)
        return true
    end
    if opts.alignment then
        engine.send("updateQuest", 41, opts.alignment)
        bot.wait(1200)
    end
    bot.checkpoint()
    local stalls = 0
    while bot.faction(faction).rank < target do
        local phase = pick(opts.phases)
        if not phase then
            print(opts.name .. ": no quest open at rank " .. bot.faction(faction).rank)
            return false
        end
        local before = bot.faction(faction).rep
        local ok, err = round(opts.name, phase, faction)
        if not ok then
            print(opts.name .. ": " .. tostring(err))
            return false
        end
        if bot.faction(faction).rep == before then
            stalls = stalls + 1
            if stalls >= 3 then
                print(opts.name .. ": quest " .. phase.quest
                    .. " paid no reputation three times, stopping")
                return false
            end
        else
            stalls = 0
        end
    end
    print(opts.name .. ": rank " .. target .. " reached")
    return true
end

return M
