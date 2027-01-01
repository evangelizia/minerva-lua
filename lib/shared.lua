local M = {}

local REWARD_TIMEOUT = 20000
-- A reward that cannot fit the bag (a full pool keeps a new stack out) will
-- not land by waiting longer, so a blocked reward gets a short wait before the
-- error names the full pool.
local BLOCKED_REWARD_TIMEOUT = 3000
local COLLECT_TIMEOUT = 30000
local COLLECT_PACE = 1000
local HUNT_TIMEOUT = 600000
-- A helper collect waits on members collecting paced nodes alongside
-- the host, plus their travel and assembly, so it gets longer than a
-- collect the host runs for its own bag.
local HELPER_COLLECT_TIMEOUT = 120000

local function name_key(text)
    local collapsed = tostring(text or ""):gsub("%s+", " ")
    return collapsed:match("^%s*(.-)%s*$"):lower()
end

-- True when this leader is holding a helper session (a shared quest
-- it already completed, opened by its accept or explicitly): its
-- gathers then gate on the members' counts rather than its own bag,
-- which never gains a completed quest's drops. Detected here so
-- plain script hunts and collects help their members without every
-- caller passing helper = true.
local function hostHelperActive()
    if not bot.isLeader() then return false end
    local spec = engine.shared.get("party:quest")
    if type(spec) ~= "table" or spec.host ~= engine.player.name then return false end
    local state = bot.party.quest.selfState(spec)
    return state == "helper"
end

function M.waitFor(item, qty, opts)
    opts = opts or {}
    local timeout = opts.timeout or REWARD_TIMEOUT
    local poll = opts.poll or 250
    local spent = 0
    while bot.inventory.count(item) < (qty or 1) do
        if spent >= timeout then return false end
        spent = spent + bot.wait(poll)
    end
    return true
end

function M.registerRewards(q)
    if not q then return end
    local data = q.data()
    local kinds = data and data.reward_items
    -- Roll, random and chosen rewards can land on the floor like monster
    -- drops (Dark Elf Pearl off 9339, Mage's Gratitude off 6182 do), so
    -- register those lists too, not just the always-given bag rewards.
    -- Registering every choice is harmless: unchosen rewards never appear
    -- on the floor, and the chosen one is picked up when it does.
    for _, kind in ipairs({ "itemsS", "itemsC", "itemsR", "itemsrand" }) do
        for _, reward in ipairs((kinds and kinds[kind]) or {}) do
            if reward.item_id and reward.item_id > 0 then bot.drop.add(reward.item_id) end
            if reward.name and reward.name ~= "" then bot.drop.add(reward.name) end
        end
    end
end

-- The reason a reward cannot enter the bag, or nil when there is room (or the
-- engine has no capacity data). The client caps the bag and misc pools
-- separately at iBagSlots; a new stack needs a free slot in its pool.
local function rewardSpaceProblem(item_id, qty)
    if type(bot.inventory.spaceFor) ~= "function" then return nil end
    local fits, why = bot.inventory.spaceFor(item_id, qty)
    if fits then return nil end
    return why
end

-- Waits for one reward item and claims its floor drop while waiting: a new
-- stack (a scroll the account does not hold yet) is delivered as a dropItem
-- instead of a bag grant, so the pickup has to run even when the caller did
-- not register the reward (register_rewards = false).
local function waitReward(item_id, qty, opts)
    local blocked = rewardSpaceProblem(item_id, qty)
    local timeout = opts.timeout or REWARD_TIMEOUT
    if blocked then timeout = math.min(timeout, BLOCKED_REWARD_TIMEOUT) end
    local poll = opts.poll or 250
    local spent = 0
    while bot.inventory.count(item_id) < qty do
        if type(bot.drop) == "table" and bot.drop.pickup then
            bot.drop.pickup({ item_id })
        end
        if spent >= timeout then return false, blocked end
        spent = spent + bot.wait(poll)
    end
    return true
end

function M.waitRewards(q, opts)
    opts = opts or {}
    local data = q.data()
    local kinds = data and data.reward_items
    -- Callers farming one output of a multi-reward quest name the
    -- rewards they wait for in opts.only_reward_names; the rest
    -- still grant, they just do not gate the turn-in. A reward that
    -- never lands in the bag (a full bag keeps a new stack out)
    -- must not fail a farm that never wanted it.
    local only = nil
    if opts.only_reward_names then
        only = {}
        for _, name in ipairs(opts.only_reward_names) do
            only[name_key(name)] = true
        end
    end
    local function wanted(reward)
        return only == nil or not reward.name or reward.name == ""
            or only[name_key(reward.name)] == true
    end
    local rewards = kinds and kinds.itemsS
    for _, reward in ipairs(rewards or {}) do
        if wanted(reward) then
            local id = reward.item_id
            if id and id > 0 then
                local arrived, blocked = waitReward(id, reward.qty or 1, opts)
                if not arrived then
                    return false, "quest " .. tostring(q.id) .. " reward "
                        .. tostring(reward.name or id) .. " did not arrive"
                        .. (blocked and (" (" .. blocked .. ")") or "")
                end
            end
        end
    end
    -- The chosen reward can land on the floor instead of the bag, so wait
    -- for it the same way.
    local picked = q.rewardChoice and q.rewardChoice(opts.choice) or nil
    if picked ~= nil then
        for _, reward in ipairs((kinds and kinds.itemsC) or {}) do
            if reward.item_id == picked and wanted(reward) then
                local arrived, blocked = waitReward(picked, reward.qty or 1, opts)
                if not arrived then
                    return false, "quest " .. tostring(q.id) .. " reward "
                        .. tostring(reward.name or picked) .. " did not arrive"
                        .. (blocked and (" (" .. blocked .. ")") or "")
                end
            end
        end
    end
    return true
end

function M.acceptQuest(id, opts)
    opts = opts or {}
    local q = bot.quest(id)
    local accepted, err = q.accept()
    if accepted then return q end
    local data = q.data()
    if opts.skip_once and data and data.once
        and tostring(err):lower():find("one time quest only", 1, true) then
        return nil
    end
    return nil, err
end

function M.turnIn(q, opts)
    opts = opts or {}
    if not q then return false, "no accepted quest to turn in" end
    -- Rewards can land on the floor instead of the bag (Nation Round
    -- medals off the ShadowBlast quests do), so registering rewards for
    -- pickup is the default; register_rewards = false opts out.
    if opts.register_rewards ~= false then M.registerRewards(q) end
    -- A quest with choosable rewards cannot turn in without a pick; taking
    -- the first offered choice keeps generic quest runners moving.
    local choice = opts.choice
    if choice == nil and q.rewardChoice then choice = q.rewardChoice() end
    local ok, err = q.turnIn(choice, opts.times)
    -- A lost reply is not a refusal: when the server never answered, the
    -- turn-in may not have landed at all. Resend only while the quest is
    -- still accepted with its items in the bag (nothing was consumed);
    -- a turn-in the server did process leaves the quest completed or no
    -- longer accepted, so it is never spent twice.
    local attempts = 0
    while not ok and err == "no answer from the server" and attempts < 2 do
        attempts = attempts + 1
        if q.status and q.status() == "completed" then
            ok, err = true, nil
            break
        end
        if not (q.isAccepted and q.isAccepted()
            and q.isReady and q.isReady(opts.times)) then
            break
        end
        bot.wait(1250)
        ok, err = q.turnIn(choice, opts.times)
    end
    if not ok then return false, err end
    if opts.wait_rewards ~= false then
        local waited, waitErr = M.waitRewards(q, opts)
        if not waited then return false, waitErr end
    end
    return true
end

-- A slotted quest counts completed once its chain slot reaches the quest's
-- value; unslotted quests fall back to their completion status.
function M.chainCompleted(q)
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return q.isCompleted() end
    -- A nil or 0 chain value carries no slot progress (see q.isCompleted):
    -- fall back to the quest's own completion status instead.
    if not data.value or data.value <= 0 then return q.isCompleted() end
    return bot.questValue(data.slot) >= data.value
end

-- Moves a quest's chain slot forward to its value (Skua's UpdateQuest):
-- some hunts expect the chain opened first. Answers true, or false and
-- why; a chain value that does not move answers true with the warning as
-- the second value, for callers that only log it.
function M.updateChain(questId, timeout)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. questId .. " did not load: " .. tostring(why)
    end
    local data = q.data()
    if not data or not data.slot or not data.value then
        return false, "quest " .. questId .. " has no chain slot"
    end
    if bot.questValue(data.slot) >= data.value then return true end
    engine.send("updateQuest", data.slot, data.value)
    if not q.waitChain(timeout or 3000) then
        -- The server refuses jumps it did not earn (slot 196 stays at 1
        -- on an account that never played Mind Games), so the packet
        -- alone never opens hunts whose map gates on the client-side
        -- chain value (treetitanbattle ejects the avatar until Mind
        -- Games reads complete). Skua's UpdateQuest is a fake-complete,
        -- so fake the host client's slot the same way when the server
        -- did not move it; headless accounts have no client slot to
        -- fake and keep the warning.
        if bot.setQuestValue and bot.setQuestValue(data.slot, data.value, 5000)
            and bot.questValue(data.slot) >= data.value then
            return true
        end
        return true, "quest " .. questId .. " chain value did not update"
    end
    return true
end

-- Runs one quest from completion check through accept, its hunt/collect
-- steps, and turn-in. Steps are raw hunt needs or `{ collect = ... }`; a
-- `{ kill = need }` step is accepted too. Hunts never time out by default
-- (opts.timeout overrides, false for none): quest drops can be very
-- low-rate, and a timed-out hunt would abandon the quest mid-way. opts:
-- wait_rewards, register_rewards, hunt_first, wait_chain, chain_timeout,
-- choice, timeout. When the host already completed the quest and quest
-- accounts are behind it, the steps run as their helper instead (see
-- bot.party.quest.helperSession) and the quest answers once they turn in.
function M.completeQuest(id, map, steps, opts)
    opts = opts or {}
    local q = bot.quest(id)
    local helper_session
    if q.isCompleted() then
        helper_session = bot.party.quest.helperSession(id, opts.choice, opts.times)
        if not helper_session then return true end
    end
    local accepted
    if not helper_session then
        local acceptErr
        accepted, acceptErr = M.acceptQuest(id, { skip_once = true })
        if not accepted then
            if acceptErr then
                return false, "quest " .. id .. " did not accept: " .. tostring(acceptErr)
            end
            return true
        end
        if accepted.isAccepted and not accepted.isAccepted() then
            return false, "quest " .. id .. " accept did not stick (not accepted server-side)"
        end
        -- A multi turn-in is shared from the hunt on, not learned at
        -- turn-in: member counts and hunt barriers scale to the full
        -- count (see bot.party.quest.publishTimes).
        if opts.times then bot.party.quest.publishTimes(id, opts.times) end
    end
    for _, step in ipairs(steps or {}) do
        if step.collect then
            local collect_opts
            if helper_session then
                collect_opts = { helper = true,
                    timeout = type(opts.timeout) == "number" and opts.timeout
                        or HELPER_COLLECT_TIMEOUT }
            end
            local collected, err = M.collectMapItems(map, step.collect, collect_opts)
            if not collected then
                if helper_session then bot.party.quest.clearHelper(helper_session) end
                return false, "quest " .. id .. " " .. tostring(err)
            end
        else
            local need = step.kill or step
            local hunt_opts = { hunt_first = opts.hunt_first,
                timeout = opts.timeout or false, temp = opts.temp,
                helper = helper_session ~= nil }
            if not helper_session then hunt_opts.quest = accepted end
            local ok, err = M.huntItem(map, need, hunt_opts)
            if not ok then
                if helper_session then
                    bot.party.quest.clearHelper(helper_session)
                    return false, "quest " .. id .. " hunt " .. tostring(need.item)
                        .. " failed: " .. tostring(err)
                end
                -- A cutscene or dialogue can finish the quest mid-hunt
                -- (the Citadel bosses do this): the temp item stops
                -- dropping once the quest is gone, so the hunt aborts,
                -- but the quest is done and needs no turn-in here.
                if q.isCompleted() or M.chainCompleted(q) then
                    return true
                end
                return false, "quest " .. id .. " hunt " .. tostring(need.item)
                    .. " failed: " .. tostring(err)
            end
        end
    end
    if helper_session then
        local helped, why = bot.party.quest.finishHelper(helper_session)
        if not helped then
            return false, "quest " .. id .. " " .. tostring(why)
        end
        if opts.wait_chain then q.waitChain(opts.chain_timeout) end
        return true
    end
    local turned, turnErr = M.turnIn(q, {
        wait_rewards = opts.wait_rewards,
        register_rewards = opts.register_rewards,
        choice = opts.choice,
        times = opts.times,
    })
    if not turned then
        -- The turn-in itself landed but a reward never showed in the bag
        -- (a full bag keeps equipment rewards out): when the quest reads
        -- completed anyway, the step is done and the reward wait is the
        -- only thing that failed.
        if q.isCompleted() or M.chainCompleted(q) then
            return true
        end
        return false, "quest " .. id .. " turn-in failed: " .. tostring(turnErr)
    end
    if opts.wait_chain then q.waitChain(opts.chain_timeout) end
    return true
end

-- True when every reporting party member holds the collected counts.
local function partyCollectDone(items)
    for _, need in ipairs(items) do
        if not bot.party.huntDone(need.item, need.qty or 1) then return false end
    end
    return true
end

-- bot.travel raises when a join never lands (its own retry budget
-- is spent inside it); its false answer is only a failed cell entry
-- after a join that landed. The helpers below answer ok/err instead
-- of killing the calling script, so they travel through this soft
-- wrapper: the travel answer on success, false plus the join reason
-- on a raise.
local function travelSoft(map, cell, pad)
    local called, arrived = pcall(bot.travel, map, cell, pad)
    if not called then return false, tostring(arrived) end
    return arrived
end

function M.collectMapItems(map, items, opts)
    opts = opts or {}
    local helper = opts.helper or hostHelperActive()
    local timeout = opts.timeout
        or (helper and HELPER_COLLECT_TIMEOUT or COLLECT_TIMEOUT)
    local pace = opts.pace or COLLECT_PACE
    local arrived, joinErr = travelSoft(map)
    if arrived == false then
        return false, "could not join " .. tostring(map) .. ": " .. tostring(joinErr)
    end
    if bot.player.map == nil or name_key(bot.player.map) ~= name_key(map) then
        return false, "could not join " .. tostring(map)
    end
    -- Some map items land as floor drops instead of going straight to the
    -- bag (Safiria's Spirit Orb in maxius, say): register them so the wait
    -- ticks sweep-claim the drop, and so an auto-reject run keeps it.
    for _, need in ipairs(items) do
        if need.item then bot.drop.add(need.item) end
    end
    -- Quest accounts collect the same nodes in parallel while a party
    -- quest is active; the loop below also waits for their counts.
    bot.party.collectStart(map, items, nil, pace)
    if helper then
        -- Helper collect: the host's own bag does not gate the wait,
        -- the members' counts do. They collect from the plan above;
        -- the host only waits (and touches the shared quest).
        local helper_started = engine.now()
        while true do
            local all = true
            for _, need in ipairs(items) do
                if not bot.party.quest.membersHave(need.item, need.qty or 1) then
                    all = false
                    break
                end
            end
            if all then return true end
            if engine.now() - helper_started >= timeout then
                return false, "party members did not collect in " .. tostring(map)
            end
            bot.wait(100)
        end
    end
    local function firstMissing()
        for _, need in ipairs(items) do
            if bot.inventory.count(need.item) < (need.qty or 1) then return need end
        end
    end
    local started = engine.now()
    local seen = {}
    while firstMissing() or not partyCollectDone(items) do
        if engine.now() - started >= timeout then
            local need = firstMissing()
            if need then
                return false, "map item " .. tostring(need.send) .. " ("
                    .. tostring(need.item) .. ") did not arrive in " .. tostring(map)
            end
            return false, "party members did not collect in " .. tostring(map)
        end
        if firstMissing() then
            for _, need in ipairs(items) do
                local want = need.qty or 1
                local held = bot.inventory.count(need.item)
                if seen[need.item] == nil then seen[need.item] = held end
                if held > seen[need.item] then
                    seen[need.item] = held
                    engine.log("collect", tostring(need.item), held .. "/" .. want)
                end
                if held < want then
                    engine.send("getMapItem", need.send)
                    bot.wait(pace)
                end
            end
        else
            bot.wait(100)
        end
    end
    return true
end

-- Collects quest items from several map nodes whose send ids are not
-- known to pair one-to-one with the items (Skua's GetMapItems sends a
-- whole list until the requirements land): every send fires each round
-- until every item in `items` ({ item, qty }) is held. Answers true, or
-- false and why.
function M.collectSends(map, sends, items, opts)
    opts = opts or {}
    local timeout = opts.timeout or 120000
    local helper = opts.helper or hostHelperActive()
    local pace = opts.pace or COLLECT_PACE
    local arrived, joinErr = travelSoft(map)
    if arrived == false then
        return false, "could not join " .. tostring(map) .. ": " .. tostring(joinErr)
    end
    if bot.player.map == nil or name_key(bot.player.map) ~= name_key(map) then
        return false, "could not join " .. tostring(map)
    end
    -- Floor-drop map items are claimed by the wait sweep, as in
    -- collectMapItems above.
    for _, need in ipairs(items) do
        if need.item then bot.drop.add(need.item) end
    end
    bot.party.collectStart(map, items, sends, pace)
    if helper then
        -- Helper collect: the host's own bag does not gate the wait,
        -- the members' counts do, the way collectMapItems waits.
        local helper_started = engine.now()
        while true do
            local all = true
            for _, need in ipairs(items) do
                if not bot.party.quest.membersHave(need.item, need.qty or 1) then
                    all = false
                    break
                end
            end
            if all then return true end
            if engine.now() - helper_started >= timeout then
                return false, "party members did not collect in " .. tostring(map)
            end
            bot.wait(100)
        end
    end
    local function firstMissing()
        for _, need in ipairs(items) do
            if bot.inventory.count(need.item) < (need.qty or 1) then return need end
        end
    end
    local started = engine.now()
    local seen = {}
    while firstMissing() or not partyCollectDone(items) do
        if engine.now() - started >= timeout then
            local need = firstMissing()
            if need then
                return false, "map items for " .. tostring(need.item) .. " did not arrive in "
                    .. tostring(map)
            end
            return false, "party members did not collect in " .. tostring(map)
        end
        if firstMissing() then
            for _, need in ipairs(items) do
                local held = bot.inventory.count(need.item)
                if seen[need.item] == nil then seen[need.item] = held end
                if held > seen[need.item] then
                    seen[need.item] = held
                    engine.log("collect", tostring(need.item), held .. "/" .. (need.qty or 1))
                end
            end
            for _, send in ipairs(sends) do
                engine.send("getMapItem", send)
                bot.wait(pace)
            end
        else
            bot.wait(100)
        end
    end
    return true
end

-- Temporary quest items can share a name with a permanent item (the
-- alchemy reagent Trollola Nectar, say), so a quest hunt that asks for
-- opts.temp counts only the temporary rows.
local function bagCount(item, opts)
    if opts and opts.temp then
        return bot.inventory.count(item, { temp = true })
    end
    return bot.inventory.count(item)
end

function M.huntInCell(map, cell, pad, monster, item, qty, opts)
    opts = opts or {}
    local helper = opts.helper or hostHelperActive()
    qty = qty or 1
    local session = bot.party.huntStart(item, qty)
    local function finish(ok, why)
        bot.party.huntFinish(session)
        return ok, why
    end
    if helper then
        if bot.party.quest.membersHave(item, qty) then return finish(true) end
    elseif bagCount(item, opts) >= qty and bot.party.huntDone(item, qty) then
        return finish(true)
    end
    local arrived, travelErr = travelSoft(map, cell, pad)
    if arrived == false and travelErr == nil then
        -- A slow map load can fail the first entry (the walk is refused
        -- while the client SWF is still loading, then the transfer hits
        -- "already in room"); by a retry the frame has settled. Three
        -- tries, like ensureInCell below, before giving up on the join.
        for _ = 1, 3 do
            bot.wait(1000)
            arrived, travelErr = travelSoft(map, cell, pad)
            if arrived then break end
            if travelErr ~= nil then break end
        end
    end
    if arrived == false then
        return finish(false, "could not join " .. tostring(map)
            .. (travelErr and (": " .. travelErr) or ""))
    end
    if engine.player.map == nil or name_key(engine.player.map) ~= name_key(map) then
        return finish(false, "could not join " .. tostring(map))
    end
    -- A first entry can throw the avatar into another cell (a cutscene
    -- cell, an entry cell on resume); re-enter instead of giving up. The
    -- map counts too: entry cell names like Enter repeat across maps, so
    -- a cell match alone reads as arrived in the wrong map (an ejection
    -- back to livingdungeon during the treetitanbattle hunt left the
    -- loop waiting in livingdungeon Enter for a monster that is in
    -- treetitanbattle Enter).
    local function inHuntCell()
        local now = bot.cell()
        return now ~= nil and name_key(now) == name_key(cell)
            and engine.player.map ~= nil
            and name_key(engine.player.map) == name_key(map)
    end
    local function ensureInCell()
        for _ = 1, 3 do
            if inHuntCell() then return true end
            if travelSoft(map, cell, pad) == false then return false end
        end
        return inHuntCell()
    end
    if not ensureInCell() then
        return finish(false, "could not reach " .. tostring(cell))
    end
    bot.checkpoint()
    bot.drop.add(item)
    local query
    if type(monster) == "number" then
        local id = monster
        query = function(found) return found == id end
    elseif monster then
        local wanted = name_key(monster)
        query = function(_, row)
            return row and row.name and name_key(row.name) == wanted
        end
    else
        query = function() return true end
    end
    local timeout = opts.timeout
    if timeout == nil then timeout = HUNT_TIMEOUT end
    -- A helper hunt ends on the members' counts, not the host's bag,
    -- which may never move: an unbounded hunt needs the default bound.
    if helper and timeout == false then timeout = HUNT_TIMEOUT end
    local started = engine.now()
    -- Quest hunts: a temp item only drops while its quest is genuinely
    -- accepted server-side, so a stale accept spins here killing forever.
    -- Abort after a long run of kills with no count increase instead.
    -- The limit is generous: real quest drops can be very low-rate, and a
    -- rerun resumes with whatever temp items already landed.
    -- A helper hunt's progress is the members' counts, not the host bag
    -- this limit watches, so it does not apply there.
    local stallLimit = opts.quest and not helper
        and (opts.max_stalls or 200) or nil
    local stalls = 0
    local lastCount = bagCount(item, opts)
    while true do
        if helper then
            if bot.party.quest.membersHave(item, qty) then break end
        elseif bagCount(item, opts) >= qty and bot.party.huntDone(item, qty) then
            break
        end
        -- A temp item only drops while its quest is accepted. When the
        -- quest goes away mid-hunt (a boss cutscene or dialogue can turn
        -- it in itself), the item can never land, so stop instead of
        -- grinding the respawn: callers that sent a quest check whether
        -- it completed, and plain hunts report the loss as this failure.
        -- A helper host's quest is completed, not accepted, and its
        -- members' drops are what count.
        if not helper and opts.quest and opts.quest.isAccepted
            and not opts.quest.isAccepted() then
            bot.checkpoint(nil)
            return finish(false, "quest " .. tostring(opts.quest.id)
                .. " is no longer accepted, so " .. tostring(item)
                .. " cannot drop (it may have completed through a"
                .. " cutscene or dialogue)")
        end
        local nowCount = bagCount(item, opts)
        if nowCount > lastCount then
            lastCount = nowCount
            stalls = 0
        end
        if stallLimit and stalls >= stallLimit then
            bot.checkpoint(nil)
            return finish(false, "no progress after " .. stalls
                .. " kills hunting " .. tostring(item)
                .. " (quest " .. tostring(opts.quest.id)
                .. " may not be accepted server-side)")
        end
        local remaining
        if timeout then
            remaining = timeout - (engine.now() - started)
            if remaining <= 0 then
                bot.checkpoint(nil)
                return finish(false, "hunt timed out: " .. tostring(item))
            end
        end
        -- A cutscene ending can land the avatar in another cell than the
        -- hunt cell (or another map with a cell of the same name); go
        -- back to the hunt (checkpoint) cell instead of waiting here for
        -- a monster that will never spawn in this cell.
        local now = bot.cell()
        if now and not inHuntCell() then
            if not ensureInCell() then
                bot.checkpoint(nil)
                return finish(false, "could not reach " .. tostring(cell))
            end
            bot.checkpoint()
        end
        if bot.monster(query) then
            local result = bot.kill(query, {
                timeout = remaining, untargeted = opts.untargeted,
                stop_on_death = true,
            })
            bot.drop.pickup({ item })
            if result == "killed" then
                stalls = stalls + 1
            else
                bot.wait(250)
            end
        else
            bot.wait(250)
        end
    end
    bot.checkpoint(nil)
    return finish(true)
end

function M.monsterCell(monster)
    if type(monster) == "number" then
        local row = engine.placements()[monster]
        return row and row.cell
    end
    local wanted = name_key(monster)
    local rows = {}
    for id, row in pairs(engine.placements()) do
        if row.cell and row.name and name_key(row.name) == wanted then
            rows[#rows + 1] = { id = id, cell = row.cell }
        end
    end
    table.sort(rows, function(a, b) return a.id < b.id end)
    return rows[1] and rows[1].cell
end

function M.huntMonster(map, monster, item, qty, opts)
    -- Already holding the drop: skip the trip entirely, the way
    -- huntInCell answers its own count check before travelling. A
    -- helper hunt asks about the members' counts instead.
    if (opts and opts.helper) or hostHelperActive() then
        if bot.party.quest.membersHave(item, qty or 1) then return true end
    elseif bagCount(item, opts) >= (qty or 1)
        and bot.party.huntDone(item, qty or 1) then
        return true
    end
    local arrived, joinErr = travelSoft(map)
    if arrived == false then
        return false, "could not join " .. tostring(map)
            .. (joinErr and (": " .. joinErr) or "")
    end
    if bot.player.map == nil or name_key(bot.player.map) ~= name_key(map) then
        return false, "could not join " .. tostring(map)
    end
    local cell = M.monsterCell(monster)
    if not cell then
        return false, "no placement for " .. tostring(monster)
    end
    return M.huntInCell(map, cell, nil, monster, item, qty, opts)
end

function M.huntItem(map, need, opts)
    opts = opts or {}
    if opts.helper then
        -- A helper hunt is gated by the members' counts, not the host
        -- bag: search by drop first, fall back to the pinned monster.
        -- The helper case assumes a helper session is open
        -- (bot.party.quest.helperSession, via completeQuest).
        if need.cell then
            return M.huntInCell(map, need.cell, need.pad or "Left", need.monster,
                need.item, need.qty, opts)
        end
        local ok, err = bot.hunt(need.item, need.qty,
            { map = map, monster = need.monster, timeout = opts.timeout,
                temp = opts.temp, helper = true })
        if ok then return true end
        if not need.monster then return false, err end
        local killed, killErr = M.huntMonster(map, need.monster, need.item,
            need.qty, opts)
        if killed then return true end
        return false, killErr or err
    end
    if need.cell then
        return M.huntInCell(map, need.cell, need.pad or "Left", need.monster,
            need.item, need.qty, opts)
    end
    if opts.hunt_first then
        local ok, err = bot.hunt(need.item, need.qty,
            { map = map, monster = need.monster, timeout = opts.timeout,
                quest = opts.quest, temp = opts.temp })
        if ok then return true end
        if not need.monster then return false, err end
        local killed, killErr = M.huntMonster(map, need.monster, need.item,
            need.qty, opts)
        if killed then return true end
        return false, killErr or err
    end
    if not need.monster then
        return false, "no monster for " .. tostring(need.item)
    end
    return M.huntMonster(map, need.monster, need.item, need.qty, opts)
end

local checkpointArea

function M.huntWithCheckpoint(req, opts)
    opts = opts or {}
    if req.cell or req.pad then
        -- bot.travel raises when the join itself never lands; its
        -- false answer is only a failed cell entry. Report the raise
        -- as this helper's hunt failure instead of killing the
        -- calling script with a traceback.
        local called, arrived = pcall(bot.travel, req.map, req.cell, req.pad)
        if not called then
            return false, tostring(arrived)
        end
        if arrived == false then
            return false, "could not enter " .. tostring(req.map)
                .. (req.cell and (" " .. tostring(req.cell)) or "")
        end
    end
    local function checkpoint()
        local area = engine.player.area
        if area and area ~= checkpointArea then
            checkpointArea = area
            bot.checkpoint()
        end
    end
    if req.cell or req.pad then checkpoint() end
    local timeout = opts.timeout
    if timeout == nil then timeout = req.timeout end
    -- bot.hunt travels by map itself when no cell was entered above,
    -- so its join failure raises the same way; convert it too.
    local called, ok, err = pcall(bot.hunt, req.item, req.qty, {
        map = req.map,
        monster = req.monster,
        timeout = timeout,
    })
    if not called then
        if not (req.cell or req.pad) then checkpoint() end
        return false, tostring(ok)
    end
    if not (req.cell or req.pad) then checkpoint() end
    return ok, err
end

function M.withdrawBank(item, opts)
    opts = opts or {}
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(item, "bank")
    if stored == 0 then return 0 end
    local timeout = opts.timeout or 5000
    local poll = opts.poll or 250
    local warning = engine.player.warning
    local warn_seq = warning and warning.seq or 0
    for attempt = 1, 2 do
        local ok, err = bot.inventory.bankWithdraw(item)
        if not ok then return 0, err end
        local spent = 0
        while bot.inventory.count(item, "bank") >= stored and spent < timeout do
            spent = spent + bot.wait(poll)
        end
        local now = bot.inventory.count(item, "bank")
        if now < stored then return stored - now end
        if attempt == 1 then
            -- A stale snapshot can name a CharItemID the server has moved
            -- on from: reload once and try the fresh stack before giving up.
            bot.inventory.bankLoad()
            stored = bot.inventory.count(item, "bank")
            if stored == 0 then return 0 end
        else
            local fresh = engine.player.warning
            local why = fresh and fresh.seq ~= warn_seq and fresh.msg or nil
            return 0, "bank withdrawal of " .. tostring(item) .. " did not finish"
                .. (why and (": " .. tostring(why)) or "")
        end
    end
end

function M.ensureBag(item, qty, opts)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    local moved, err = M.withdrawBank(item, opts)
    if err then return false, err end
    local have = bot.inventory.count(item)
    if have >= qty then return true end
    return false, "only " .. have .. "/" .. qty .. " " .. tostring(item)
        .. " in the bag after withdrawing " .. tostring(moved)
end

-- Buys a merge-shop row and waits until it lands in the bag. Merge
-- turn-ins count from the bag and house, not the bank, so banked
-- turn-ins are drawn into the bag first (read from the row at
-- runtime). Answers true, or false and why. opts.shopItemId picks
-- one specific row by its ShopItemID (Skua's BuyItem shopItemID
-- argument) when several rows share the item -- `item` still names
-- what to count on arrival.
function M.buyAndWait(shopId, map, item, qty, opts)
    qty = qty or 1
    opts = opts or {}
    local shop = bot.shop(shopId, map)
    local opened = pcall(function() shop:open() end)
    local row
    if opened then
        if opts.shopItemId then
            local info = shop:info()
            for _, candidate in ipairs((info and info.items) or {}) do
                if candidate.shop_item_id == opts.shopItemId then
                    row = candidate
                    break
                end
            end
        else
            local rowOk, found = pcall(function() return shop:row(item) end)
            if rowOk then row = found end
        end
    end
    local function ensureTurnins(want)
        if not (row and row.turnin) then return end
        local stack = row.qty and row.qty > 0 and row.qty or 1
        local merges = math.ceil(want / stack)
        for _, need in ipairs(row.turnin) do
            M.ensureBag(need.item_id, need.qty * merges)
        end
    end
    -- A buy can be refused against the client's shop cooldown or
    -- land late or short: Shop:buy answers true after sending,
    -- without checking the server took it. Retry the shortfall a
    -- few times (each arrival wait also spaces the buys past the
    -- cooldown) instead of failing the whole run on the first
    -- miss; deterministic buy problems (missing turn-ins, funds)
    -- still return at once.
    local target = bot.inventory.count(item) + qty
    for attempt = 1, 3 do
        local shortfall = target - bot.inventory.count(item)
        if shortfall <= 0 then return true end
        ensureTurnins(shortfall)
        local before = bot.inventory.count(item)
        local called, bought, err = pcall(function()
            if opts.shopItemId then
                return shop:buyShopItemId(opts.shopItemId, shortfall,
                    { coins = opts.coins })
            end
            return shop:buy(item, shortfall, { coins = opts.coins })
        end)
        if not called then
            return false, "shop " .. shopId .. " failed: " .. tostring(bought)
        end
        if not bought then return false, tostring(err) end
        if M.waitFor(item, before + shortfall, { timeout = 5000 }) then
            return true
        end
        if attempt < 3 then
            -- Grants that landed in the bank still count once drawn in.
            M.withdrawBank(item)
        end
    end
    return false, tostring(item) .. " did not arrive after buying it"
end

-- Repeats one quest cycle (accept, harvest, turn in) until the
-- reward reaches quant in the bag. harvest answers ok, err, capped;
-- choice is the turn-in reward pick (name or id), nil for the
-- quest's first offered choice. A reward granted by roll
-- (itemsR/itemsrand, e.g. Bright Aura off quest 2163) misses
-- most turn-ins: those cycles repeat the harvest instead of
-- stopping, up to opts.maxStalls missed turn-ins in a row
-- (defaults: 3 for a guaranteed reward, 40 for a roll).
function M.cycleQuest(questId, reward, quant, choice, harvest, opts)
    opts = opts or {}
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. questId .. " did not load: "
            .. tostring(why)
    end
    -- Guaranteed rewards arrive with the turn-in (itemsS, or the
    -- picked itemsC); roll rewards land only sometimes, so a
    -- dry turn-in there is expected, not fatal. Roll arrivals
    -- land with the turn-in reply, so the wait only needs to
    -- cover that settling (and floor pickups on the wait ticks).
    local function matches(row)
        if type(reward) == "number" then return row.item_id == reward end
        return row.name ~= nil
            and row.name:lower() == tostring(reward):lower()
    end
    local rewards = q.data() and q.data().reward_items or {}
    local guaranteed = false
    for _, kind in ipairs({ "itemsS", "itemsC" }) do
        for _, row in ipairs(rewards[kind] or {}) do
            if matches(row) then guaranteed = true end
        end
    end
    local stallLimit = opts.maxStalls or (guaranteed and 3 or 40)
    local rewardWaitMs = guaranteed and 5000 or 1000
    local stalls = 0
    -- A reward stack already banked belongs to the bag total this loop
    -- works to, and grants merge into the existing stack wherever it
    -- lives: a bank stack at its stack cap silently swallows further
    -- grants (the turn-in completes, no addItems frame arrives). Draw
    -- banked rewards in first so grants land in the bag stack.
    M.ensureBag(reward, quant)
    while bot.inventory.count(reward) < quant do
        local accepted, acceptErr = M.acceptQuest(questId)
        if not accepted then
            return false, "quest " .. questId .. " did not accept: "
                .. tostring(acceptErr)
        end
        q = accepted
        local ok, err, capped = harvest()
        if not ok then return false, err, capped end
        local before = bot.inventory.count(reward)
        local turned, turnErr = M.turnIn(q, {
            choice = choice, register_rewards = true,
        })
        if not turned then
            return false, "quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if M.waitFor(reward, before + 1, { timeout = rewardWaitMs }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= stallLimit then
                return false, tostring(reward)
                    .. " did not arrive after quest " .. questId
                    .. " turn-in (stopping at "
                    .. bot.inventory.count(reward) .. "/" .. quant .. ")"
            end
        end
    end
    return true
end

function M.buyIfMissing(shopId, map, item, opts)
    opts = opts or {}
    if bot.inventory.owns(item) then return true end
    local ok, err = bot.shop(shopId, map):buy(item, opts.qty or 1)
    if not ok then return false, err end
    local timeout = opts.timeout or 5000
    local poll = opts.poll or 250
    local spent = 0
    while not bot.inventory.owns(item) and spent < timeout do
        spent = spent + bot.wait(poll)
    end
    if not bot.inventory.owns(item) then
        return false, tostring(item) .. " did not arrive after buying it"
    end
    return true
end

return M
