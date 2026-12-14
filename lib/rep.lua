-- Shared rank farm for bots/rep/*: a plan is a list of phases tried from the
-- end backwards, and the last usable one is farmed. Each phase is one quest
-- or a set of quests worked side by side on the same map:
--
--   { map = "arcangrove", member = false, quests = {
--       { id = 794, items = { { "Defeated Seed Spitter", 10 } } },
--       { id = 795, items = { { "Slain Gorillaphant", 7, "Gorillaphant" } } },
--   } }
--
-- An item is { name, qty, monster, map }; the dropper and the map are
-- optional, and the map overrides the phase's own for a quest whose items
-- come from several rooms. A quest entry may also carry
--
--   collect = { map = "tavern", items = { { send = 56, item = 1592, qty = 7 } } }
--
-- for a quest item the room hands over from a map pickup rather than a
-- monster: `send` is the map item id, `item` the quest item it grants, `qty`
-- how many. A boss a hunt cannot read (invulnerable, or swinging at its own
-- helpers) is fought by name instead:
--
--   kill = { target = "Escherion", rules = "rules.escherion", timeout = 600000 }
--
-- `Rep.chain(label, steps)` runs the same steps as one-off quests in order, for
-- an unlock chain that has to happen before a farm. A phase may also carry a single `quest` id plus `items` instead of
-- `quests`. Order the phases by how much they pay: the last one the account
-- can take is the one used, so a higher quest is picked up as soon as it
-- opens. `member = true` marks a phase for upgraded accounts only.

-- A map pickup is answered in about a second; this is the patience for one
-- item before the room is called broken.
local COLLECT_TIMEOUT = 20000
local COLLECT_PACE = 1000

local M = {}

local function entries(phase)
    if phase.quests then return phase.quests end
    return { { id = phase.quest, items = phase.items } }
end

local function unlocked(id)
    local q = bot.quest(id)
    local known = q.ensureKnown()
    if not known then return false end
    return q.isUnlocked()
end

-- Every requirement in the bag and none of it equipped, so a turn-in the
-- client would refuse is not offered.
local function turninReady(q)
    local data = q.data()
    if not data or not data.turnin then return false end
    local equipped = {}
    for _, row in pairs(engine.inventory.equipped or {}) do
        equipped[row.item_id] = true
    end
    for _, need in ipairs(data.turnin) do
        local have = engine.inventory.items[need.item]
        if not have or (have.qty or 0) < need.qty or equipped[need.item] then
            return false
        end
    end
    return true
end

local function bagQty(item)
    local row = engine.inventory.items[item]
    return row and (row.qty or 0) or 0
end

-- Map items: the server hands the quest item over when the room's own pickup
-- packet is sent from inside it, so the avatar has to stand there first.
local function collect(phase, entry)
    local plan = entry.collect
    if not plan then return true end
    local mapname = plan.map or phase.map
    local arrived, join_err = bot.travel(mapname)
    if arrived == false then
        return false, "could not join " .. tostring(mapname) .. ": " .. tostring(join_err)
    end
    for _, need in ipairs(plan.items) do
        local spent = 0
        while bagQty(need.item) < need.qty do
            if spent >= COLLECT_TIMEOUT then
                return false, "map item " .. tostring(need.send) .. " did not arrive in "
                    .. tostring(mapname)
            end
            engine.send("getMapItem", need.send)
            spent = spent + bot.wait(COLLECT_PACE)
        end
    end
    return true
end

-- One round: accept what the phase can take, collect and hunt what those
-- quests ask for, and turn in whatever is ready. A quest the account cannot
-- take yet is left out instead of ending the run. Answers the turn-ins done,
-- or nil and the first reason when none of the quests could be taken.
local function round(label, phase, faction)
    local taken, failed = {}, nil
    for _, entry in ipairs(entries(phase)) do
        local q = bot.quest(entry.id)
        local ok, err = q.accept()
        if ok then
            taken[#taken + 1] = {
                quest = q,
                items = entry.items,
                collect = entry.collect,
                kill = entry.kill,
            }
        elseif not failed then
            failed = tostring(err)
        end
    end
    if #taken == 0 then return nil, failed end
    for _, entry in ipairs(taken) do
        local collected, collect_err = collect(phase, entry)
        if not collected then return nil, collect_err end
        -- A boss whose drops a plain hunt cannot get (it may need blockers or
        -- the account's own attack rules) is fought by name instead.
        if entry.kill then
            local boss = entry.kill
            if boss.rules then bot.combat.rules(boss.target, boss.rules) end
            bot.travel(phase.map)
            bot.kill(boss.target, { timeout = boss.timeout or 600000 })
        end
        for _, need in ipairs(entry.items) do
            local hunted, hunt_err = bot.hunt(need[1], need[2],
                { map = need[4] or phase.map, monster = need[3] })
            if not hunted then return nil, hunt_err end
        end
    end
    local turned = 0
    for _, entry in ipairs(taken) do
        if turninReady(entry.quest) then
            local done, turn_err = entry.quest.turnIn()
            if not done then return nil, turn_err end
            turned = turned + 1
        end
    end
    if faction then
        local standing = bot.faction(faction)
        print(label .. ": rank " .. standing.rank .. ", rep " .. standing.rep
            .. ", " .. standing.remaining .. " to next")
    end
    return turned
end

-- Runs one-off quests in order, the way an unlock chain does: accept, gather,
-- turn in, then the next. A step the server refuses is reported and passed
-- over, so a chain the account already finished is not a failure. Answers how
-- many steps turned in.
function M.chain(label, steps)
    local done = 0
    for _, step in ipairs(steps) do
        local turned, err = round(label, { map = step.map, quests = { step } })
        if turned == nil then
            print(label .. ": quest " .. step.id .. " skipped: " .. tostring(err))
        else
            done = done + turned
        end
    end
    return done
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
    local upgraded = engine.player.upgraded and true or false
    if opts.alignment then
        engine.send("updateQuest", 41, opts.alignment)
        bot.wait(1200)
    end
    bot.checkpoint()
    local skipped = {}
    local stalls = 0
    while bot.faction(faction).rank < target do
        local phase
        for i = #opts.phases, 1, -1 do
            local candidate = opts.phases[i]
            if not skipped[candidate]
                and (not candidate.member or upgraded)
                and unlocked(entries(candidate)[1].id) then
                phase = candidate
                break
            end
        end
        if not phase then
            print(opts.name .. ": no quest open at rank " .. bot.faction(faction).rank)
            return false
        end
        local before = bot.faction(faction).rep
        local turned, err = round(opts.name, phase, faction)
        if turned == nil then
            -- The quest this phase farms is refused outright: drop it and let
            -- the next phase down try rather than ending the run.
            skipped[phase] = true
            print(opts.name .. ": quest " .. entries(phase)[1].id .. " refused, "
                .. tostring(err))
        elseif bot.faction(faction).rep == before then
            stalls = stalls + 1
            if stalls >= 3 then
                print(opts.name .. ": " .. turned .. " turn-in(s) paid no reputation, stopping")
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
