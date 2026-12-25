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
-- how many. The plan may carry a `timeout` for a long collect.
-- boss a hunt cannot read (invulnerable, or swinging at its own
-- helpers) is fought by name instead:
--
--   kill = { target = "Escherion", rules = "rules.escherion", timeout = 600000 }
--
-- A crafting quest is paid for with a shop reagent: `buy = { shop, map, item,
-- qty }`, with `item` a shop row id or a name. `times` turns the quest in that
-- many times in one round, so a single batch of the reagent is spent before the
-- next trip to the shop, and the batch stops early when the rank target lands.
--
-- `Rep.chain(label, steps)` runs the same steps as one-off quests in order, for
-- an unlock chain that has to happen before a farm. A phase may also carry a single `quest` id plus `items` instead of
-- `quests`. Order the phases by how much they pay: the last one the account
-- can take is the one used, so a higher quest is picked up as soon as it
-- opens. `member = true` marks a phase for upgraded accounts only.
-- `minRank` marks a phase the account can take only from that faction rank
-- up (a quest that needs a reputation rank to accept): below it the phase
-- down is farmed instead, and the gated phase opens as soon as the rank does.
-- `maxRank` is the mirror: the phase is only picked while the faction rank
-- is below it, so an early phase hands over to the next one at that rank.

-- A map pickup is answered in about a second; this is the patience for one
-- item before the room is called broken.
local COLLECT_TIMEOUT = 20000
-- A helper collect waits on members collecting paced nodes alongside
-- the host, plus their travel and assembly (see Shared.collectMapItems).
local HELPER_COLLECT_TIMEOUT = 120000
local COLLECT_PACE = 1000
-- Rounds that fail after their quest was accepted (a hunt that lost its
-- room, a travel the client refused) are retried this many times before the
-- phase is dropped: one transient failure must not blacklist a farmable
-- quest for the rest of the run.
local ROUND_FAIL_LIMIT = 3

local M = {}
local Shared = require("lib.shared")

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

-- Map items: the server hands the quest item over when the room's own pickup
-- packet is sent from inside it, so the avatar has to stand there first.
local function collect(phase, entry)
    local plan = entry.collect
    if not plan then return true end
    local mapname = plan.map or phase.map
    local opts = { timeout = plan.timeout or COLLECT_TIMEOUT, pace = COLLECT_PACE }
    if entry.helper_session then
        opts.helper = true
        opts.timeout = plan.timeout or HELPER_COLLECT_TIMEOUT
    end
    return Shared.collectMapItems(mapname, plan.items, opts)
end

-- Shop items: a crafting quest is paid for with a reagent the room's shop
-- sells, so the round buys its batch before turning anything in.
local function buy(entry)
    local plan = entry.buy
    if not plan then return true end
    local called, bought, err = pcall(function()
        local shop = bot.shop(plan.shop, plan.map)
        if type(plan.item) == "number" then
            return shop:buyId(plan.item, plan.qty or 1)
        end
        return shop:buy(plan.item, plan.qty or 1)
    end)
    if not called then
        return false, "could not buy " .. tostring(plan.item) .. ": " .. tostring(bought)
    end
    if not bought then
        return false, "could not buy " .. tostring(plan.item) .. ": " .. tostring(err)
    end
    return true
end

-- Turns a quest in up to `times` times in one round, which is how the crafting
-- quests work: one shop batch feeds many turn-ins. Stops early when the bag no
-- longer covers a turn-in or the rank target is reached.
local function turn_in_repeatedly(q, times, stop)
    local done = 0
    local choice = q.rewardChoice()
    while done < times do
        if stop and stop() then break end
        if not q.isReady() then break end
        local ok, err = q.turnIn(choice)
        if not ok then return done, err end
        done = done + 1
        -- Re-accept for the next turn-in only when there is one left and the
        -- rank target is not met yet; a refusal means this round is over, not
        -- that the farm broke.
        if done < times and not (stop and stop()) and not q.accept() then break end
    end
    return done
end

-- Turns in any entered quest that is already ready, mid-round: quests
-- worked side by side share their drops, so one often completes while
-- another is still being hunted, and waiting for the round's end only
-- delays it. Batch quests (times) keep their round-end turn-in, and a
-- boss quest only counts once its boss has been fought. A turned-in
-- entry is marked done so the round skips its remaining steps, unless
-- it is a repeatable quest that re-accepts right away below.
local function turn_in_ready(taken)
    local turned = 0
    for _, entry in ipairs(taken) do
        if not entry.done and not entry.helper_session and not entry.times
            and not (entry.kill and not entry.killed)
            and entry.quest.isReady() then
            local ok, err = entry.quest.turnIn(entry.quest.rewardChoice())
            if not ok then return turned, err end
            entry.done = true
            turned = turned + 1
            -- A repeatable quest re-accepts right away so its drops
            -- keep landing while the round hunts on (and a surplus bag
            -- can turn in again at round end). Once-only, daily and
            -- zero-requirement quests stay done: a re-accept would fail
            -- or re-ready instantly and loop the round.
            local data = entry.quest.data()
            if data and not data.once and not (data.field and data.field ~= "")
                and data.turnin and #data.turnin > 0
                and entry.quest.accept() then
                entry.done = false
            end
        end
    end
    return turned
end

-- One round: accept what the phase can take, collect, buy and hunt what those
-- quests ask for, and turn in whatever is ready. A quest the account cannot
-- take yet is left out instead of ending the run. Answers the turn-ins done,
-- or nil and the first reason. When no quest could be taken the third value
-- is true (the farm drops that phase for good); a round that fails after
-- accepting leaves it nil, so the farm retries the round instead.
local function round(label, phase, faction, target)
    local taken, failed = {}, nil
    local phase_entries = entries(phase)
    for _, entry in ipairs(phase_entries) do
        local q = bot.quest(entry.id)
        -- A host that already finished a one-off quest cannot accept it
        -- again, but quest accounts behind it still need the session:
        -- open it as their helper (the way Shared.completeQuest and a
        -- completed quest's turnIn do) and run the steps for them
        -- instead of skipping the quest while the party moves on.
        -- Repeatable quests get no session and accept again below.
        -- Single-quest rounds only: shared sessions nest LIFO while a
        -- round runs its entries in order, so a helper entry inside a
        -- multi-quest phase would strand its session; those keep the
        -- old refused-and-excluded answer.
        local helper_session
        if #phase_entries == 1 and bot.isLeader() and q.isCompleted() then
            helper_session = bot.party.quest.helperSession(entry.id, nil, entry.times)
        end
        if helper_session then
            taken[#taken + 1] = {
                quest = q,
                items = entry.items,
                collect = entry.collect,
                kill = entry.kill,
                buy = entry.buy,
                times = entry.times,
                helper_session = helper_session,
            }
        else
            local ok, err = q.accept()
            if ok then
                taken[#taken + 1] = {
                    quest = q,
                    items = entry.items,
                    collect = entry.collect,
                    kill = entry.kill,
                    buy = entry.buy,
                    times = entry.times,
                }
            elseif not failed then
                failed = tostring(err)
            end
        end
    end
    if #taken == 0 then return nil, failed, true end
    local function clear_helpers()
        for _, e in ipairs(taken) do
            if e.helper_session then bot.party.quest.clearHelper(e.helper_session) end
        end
    end
    local turned = 0
    -- A hunt stops mid-way when any entered quest comes ready, so the
    -- completed quest turns in now instead of after this hunt ends.
    local function any_ready()
        for _, e in ipairs(taken) do
            if not e.done and not e.helper_session and not e.times
                and not (e.kill and not e.killed)
                and e.quest.isReady() then
                return true
            end
        end
        return false
    end
    for _, entry in ipairs(taken) do
        if not entry.done then
            local collected, collect_err = collect(phase, entry)
            if not collected then
                clear_helpers()
                return nil, collect_err
            end
            -- A boss whose drops a plain hunt cannot get (it may need blockers or
            -- the account's own attack rules) is fought by name instead.
            if entry.kill then
                local boss = entry.kill
                -- A helper host whose members are all already finished
                -- with this quest does not need the boss fight at all:
                -- every member reporting done, helper or error (or
                -- holding the items) counts as holding them here.
                local members_done = false
                if entry.helper_session then
                    members_done = true
                    for _, need in ipairs(entry.items or {}) do
                        if not bot.party.quest.membersHave(need[1], need[2] or 1) then
                            members_done = false
                            break
                        end
                    end
                end
                if not members_done then
                    if boss.rules then bot.combat.rules(boss.target, boss.rules) end
                    bot.travel(phase.map)
                    bot.kill(boss.target, { timeout = boss.timeout or 600000 })
                end
                entry.killed = true
            end
            for _, need in ipairs(entry.items) do
                if entry.done then break end
                local hunted, hunt_err
                repeat
                    hunted, hunt_err = bot.hunt(need[1], need[2],
                        { map = need[4] or phase.map, monster = need[3],
                            quest = not entry.helper_session and entry.quest or nil,
                            helper = entry.helper_session ~= nil,
                            stop_when = not entry.helper_session and any_ready or nil })
                    if not hunted then
                        clear_helpers()
                        return nil, hunt_err
                    end
                    local early, early_err = turn_in_ready(taken)
                    if early_err then
                        clear_helpers()
                        return nil, early_err
                    end
                    turned = turned + early
                until hunt_err ~= "ready" or entry.done
            end
            if not entry.done then
                -- A helper host buys nothing: batch reagents are for
                -- the host's own turn-ins, which it is not making.
                local bought, buy_err = true, nil
                if not entry.helper_session then bought, buy_err = buy(entry) end
                if not bought then
                    clear_helpers()
                    return nil, buy_err
                end
                local early, early_err = turn_in_ready(taken)
                if early_err then
                    clear_helpers()
                    return nil, early_err
                end
                turned = turned + early
            end
        end
    end
    local stop
    if faction and target then
        stop = function() return bot.faction(faction).rank >= target end
    end
    for _, entry in ipairs(taken) do
        if entry.helper_session then
            -- The steps ran for the members: wait for them to turn in
            -- on the published choice and count, the way a completed
            -- quest's own turnIn waits (see finishHelper).
            local helped, why = bot.party.quest.finishHelper(entry.helper_session)
            if not helped then
                clear_helpers()
                return nil, "quest " .. tostring(entry.quest.id) .. " " .. tostring(why)
            end
            turned = turned + 1
        elseif entry.times then
            local done, turn_err = turn_in_repeatedly(entry.quest, entry.times, stop)
            if turn_err then
                clear_helpers()
                return nil, turn_err
            end
            turned = turned + done
        elseif entry.quest.isReady() then
            local done, turn_err = entry.quest.turnIn(entry.quest.rewardChoice())
            if not done then
                clear_helpers()
                return nil, turn_err
            end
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
-- rank, alignment (the quest slot 41 value to switch to and confirm first),
-- phases.
function M.farm(opts)
    local faction = opts.faction
    local target = opts.rank or 10
    local standing = bot.faction(faction)
    if standing.rank >= target then
        print(opts.name .. ": already rank " .. standing.rank)
        return true
    end
    local upgraded = engine.player.upgraded and true or false
    if opts.alignment and bot.questValue(41) ~= opts.alignment then
        -- Switch alignment the way the client does: an injected updateQuest
        -- packet alone can leave the account on the old side, where the
        -- other side's quests accept but their drops never land. Send
        -- through the client in host mode, then confirm slot 41 took the
        -- value before farming anything.
        local function sendAlignment()
            if bot.isHost() then
                local ok = pcall(engine.call, "call", "world.sendUpdateQuestRequest",
                    { 41, opts.alignment })
                if ok then return end
            end
            engine.send("updateQuest", 41, opts.alignment)
        end
        local function waitAlignment(ms)
            local spent = 0
            while bot.questValue(41) ~= opts.alignment and spent < ms do
                spent = spent + bot.wait(250)
            end
        end
        sendAlignment()
        waitAlignment(5000)
        if bot.questValue(41) ~= opts.alignment then
            sendAlignment()
            waitAlignment(3000)
        end
        if bot.questValue(41) ~= opts.alignment then
            print(opts.name .. ": alignment did not switch to " .. opts.alignment
                .. " (still " .. bot.questValue(41) .. "), stopping")
            return false
        end
    end
    bot.checkpoint()
    local skipped = {}
    local round_fails = {}
    local stalls = 0
    while bot.faction(faction).rank < target do
        local phase
        for i = #opts.phases, 1, -1 do
            local candidate = opts.phases[i]
            if not skipped[candidate]
                and (not candidate.member or upgraded)
                and (not candidate.minRank
                    or bot.faction(faction).rank >= candidate.minRank)
                and (not candidate.maxRank
                    or bot.faction(faction).rank < candidate.maxRank)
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
        local turned, err, refused = round(opts.name, phase, faction, target)
        if turned == nil and refused then
            -- The quest this phase farms is refused outright: drop it and let
            -- the next phase down try rather than ending the run.
            skipped[phase] = true
            print(opts.name .. ": quest " .. entries(phase)[1].id .. " refused, "
                .. tostring(err))
        elseif turned == nil then
            -- The quest was accepted but the round broke anyway (the hunt
            -- lost its room, the client dropped): retry the round a few
            -- times, since the accepted quest and everything already
            -- gathered are still good, before dropping the phase.
            round_fails[phase] = (round_fails[phase] or 0) + 1
            print(opts.name .. ": quest " .. entries(phase)[1].id
                .. " round failed: " .. tostring(err) .. " (retry "
                .. round_fails[phase] .. "/" .. ROUND_FAIL_LIMIT .. ")")
            if round_fails[phase] >= ROUND_FAIL_LIMIT then
                skipped[phase] = true
                print(opts.name .. ": quest " .. entries(phase)[1].id
                    .. " kept failing, dropping it: " .. tostring(err))
            else
                bot.wait(1000)
            end
        elseif bot.faction(faction).rep == before then
            stalls = stalls + 1
            if stalls >= 3 then
                print(opts.name .. ": " .. turned .. " turn-in(s) paid no reputation, stopping")
                return false
            end
        else
            stalls = 0
            round_fails[phase] = nil
        end
    end
    print(opts.name .. ": rank " .. target .. " reached")
    return true
end

return M
