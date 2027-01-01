-- bot.lua: the shared helper layer over engine.*.
-- Loaded before every script from files/scripts/lib/bot.lua.

bot = {}

local function is_host()
    return engine.player.mode == "host"
end

-- Party leader helpers, backward-compatible with APKs built before
-- `engine.leader()` and `row.is_leader` exist. Keep `is_host()` strictly for
-- Flash/SWF bridge access.
function bot.rowIsLeader(account)
    if not account then return false end
    if account.is_leader ~= nil then return account.is_leader == true end
    return account.mode == "host"
end

function bot.isLeader()
    if type(engine.leader) == "function" then
        local lid = engine.leader()
        local me = engine.player.name
        if type(me) == "string" and me ~= "" then
            local me_lower = me:lower()
            for _, account in ipairs(engine.party()) do
                if account.id == lid then
                    return account.name ~= nil and tostring(account.name):lower() == me_lower
                end
            end
            return false
        end
    end
    return is_host()
end

local function pauses_for_host_cutscene()
    if is_host() then return true end
    local role = engine.role()
    return role == "follow" or role == "quest"
end

local function host_in_cutscene()
    if not pauses_for_host_cutscene() then return false end
    return type(engine.cutscene) == "function" and engine.cutscene() == true
end

local pause_for_cutscene

-- Host calls raise when the game movie refuses a path or throws inside one, and
-- an unguarded one ends the whole script on a raw client error. Every caller
-- here asks for a value or a refusal instead, so a host problem reads as a
-- `false, reason` like any other refusal.
local function host_get(path)
    local ok, value = pcall(engine.call, "get", path)
    if ok then return value end
    return nil, tostring(value)
end

local function host_call(path, args)
    local ok, value = pcall(engine.call, "call", path, args)
    if ok then return true, value end
    return false, tostring(value)
end

-- The cell the account is standing in. The engine reduces it from the wire,
-- but a host client that the server moved itself (a PvP mtcid) never echoes a
-- moveToCell back, so the engine's own cell can stay on the old frame. The
-- client's frame is what the server moved, and it is what the game itself
-- reports. Cached briefly, since a fight's per-tick lookups would otherwise
-- each cost a bridge round trip.
local HOST_CELL_MS = 250
local host_cell, host_cell_at

function bot.cell()
    if not is_host() then return engine.player.cell end
    local now = engine.now()
    if host_cell_at and now - host_cell_at < HOST_CELL_MS then return host_cell end
    local ok, frame = pcall(engine.call, "get", "world.strFrame")
    host_cell_at = now
    host_cell = (ok and type(frame) == "string" and frame ~= "") and frame
        or engine.player.cell
    return host_cell
end

-- Short names for the verbs scripts and helpers use most.
bot.player = engine.player

function bot.wait(ms)
    return engine.wait(ms)
end

function bot.log(...)
    engine.log(...)
end

-- True while the entry chunk runs; false inside a module `require` evaluates.
-- Capture it in a local at the top of a dual-mode file: the flag is only
-- meaningful while the chunk itself is running.
function bot.isMain()
    return MINERVA ~= nil and MINERVA.main == true
end

-- The host player's aura by name: { stacks, value, dur_ms, ... }.
function bot.aura(name)
    return engine.player.auras[name]
end

function bot.monsterByName(name)
    return bot.monster(name)
end

function bot.moveTo(cell, pad)
    return bot.move(cell, pad)
end

-- True on the host account, the one with the game client.
function bot.isHost()
    return is_host()
end

-- Quests

local QUEST_TIMEOUT = 5000
local QUEST_POLL_MS = 50
local QUEST_RETRY_MS = 1000
local QUEST_REQUEST_COOLDOWN = 1000
local CHAIN_TIMEOUT = 5000
-- The client paces these actions itself and warns when they come too quickly.
local ACCEPT_COOLDOWN = 1000
local TURN_IN_COOLDOWN = 1250
-- The client's turn-in stepper stops at this many turn-ins.
local MAX_TURN_INS = 250

local last_accept = 0
local last_turn_in = 0
local last_quest_request = -QUEST_REQUEST_COOLDOWN
local last_accept_warning

local party_quest_start
local party_quest_turn_in
local party_quest_turn_in_done
local party_quest_hunt_done
local party_quest_touch
local party_shop = {}

local function send_quests(cmd, ids)
    local wait = QUEST_REQUEST_COOLDOWN - (engine.now() - last_quest_request)
    if wait > 0 then engine.wait(wait) end
    last_quest_request = engine.now()
    engine.send(cmd, table.unpack(ids or {}))
end

function bot.getQuests(ids)
    send_quests("getQuests", ids)
end

function bot.getQuests2(ids)
    send_quests("getQuests2", ids)
end

-- The reward a turn-in picks. A quest with itemsC rewards cannot be turned in
-- without one: the client refuses, and what it sends is the reward's own
-- ItemID, not a position. Names resolve against that quest's choices only, so
-- a name that also exists elsewhere cannot pick something the server refuses.
local function reward_choice(quest_id, choice)
    local data = engine.quests()[quest_id]
    local choices = data and data.reward_items and data.reward_items.itemsC or nil
    if not choices or #choices == 0 then
        if choice ~= nil then
            -- A choice naming a reward the server grants without a
            -- pick (itemsS, itemsR or itemsrand) needs no pick
            -- either: it grants it either way. Quests 2082/2083
            -- hand out Spirit Orbs that way (one of x5/x10/x15/x20).
            local kinds = data and data.reward_items or {}
            for _, kind in ipairs({ "itemsS", "itemsR", "itemsrand" }) do
                for _, row in ipairs(kinds[kind] or {}) do
                    if row.item_id == choice
                        or (type(choice) == "string" and row.name
                            and row.name:lower() == choice:lower()) then
                        return -1
                    end
                end
            end
            return nil, "this quest has no reward to choose"
        end
        return -1
    end
    -- A pick naming a reward granted without a pick (itemsS, itemsR or
    -- itemsrand -- Termina Sigil off quest 9215, say) still has to send a
    -- real choice alongside it: the first choice goes out with the
    -- turn-in, the same fallback q.rewardChoice(prefer) makes.
    local function nonchoice_match()
        local kinds = data and data.reward_items or {}
        for _, kind in ipairs({ "itemsS", "itemsR", "itemsrand" }) do
            for _, row in ipairs(kinds[kind] or {}) do
                if row.item_id == choice
                    or (type(choice) == "string" and row.name
                        and row.name:lower() == choice:lower()) then
                    return true
                end
            end
        end
        return false
    end
    local names = {}
    for _, row in ipairs(choices) do names[#names + 1] = row.name end
    if choice == nil then
        return nil, "choose a reward: " .. table.concat(names, ", ")
    end
    if type(choice) ~= "number" and type(choice) ~= "string" then
        return nil, "a reward choice is a name or an item id"
    end
    if type(choice) == "number" then
        for _, row in ipairs(choices) do
            if row.item_id == choice then return choice end
        end
        if nonchoice_match() then return choices[1].item_id end
        return nil, "not a reward of this quest: " .. tostring(choice)
    end
    local wanted = tostring(choice):lower()
    local hits = {}
    for _, row in ipairs(choices) do
        if (row.name or ""):lower() == wanted then hits[#hits + 1] = row.item_id end
    end
    if #hits == 1 then return hits[1] end
    if #hits == 0 then
        if nonchoice_match() then return choices[1].item_id end
        return nil, "no such reward: " .. tostring(choice)
    end
    return nil, "more than one reward is named " .. tostring(choice)
end

-- The server's last answer for a quest: `{ seq, ok, msg }`, or nil when it has
-- not answered yet. `seq` counts the answers, so a reply read after sending is
-- a new one when its seq differs from the seq read before.
local function quest_reply(id)
    local data = engine.quests()[id]
    return data and data.reply or nil
end

-- Whether the client itself holds the quest, which is not the same as the
-- engine holding it: the engine reads the wire, and the SWF keeps its own copy.
local function client_knows_quest(id)
    return host_get("world.questTree." .. id .. ".QuestID") ~= nil
end

-- Loads the quest into the client, because a quest the engine knows can still
-- be missing there (a fresh client, or a reply the engine read first). The
-- client's own acceptQuest reads `questTree[id]` right after asking the server
-- for the quest, so it throws (Error #1010) while the quest is absent.
local function load_client_quest(id)
    if client_knows_quest(id) then return true end
    host_call("world.getQuests", { id })
    local spent = 0
    while not client_knows_quest(id) do
        if spent >= QUEST_TIMEOUT then return false end
        spent = spent + engine.wait(QUEST_POLL_MS)
    end
    return true
end

-- Waits for the server's answer to an accept or a turn-in, and returns true
-- once `done` holds, or false and the server's own reason. It never raises, so
-- a refusal leaves the script running.
local function await_reply(q, before, done)
    local spent = 0
    while true do
        if done() then return true end
        local reply = quest_reply(q.id)
        if reply and reply.seq ~= before then
            if reply.ok then return true end
            if reply.msg ~= "" then return false, reply.msg end
            return false, "the server refused"
        end
        if spent >= QUEST_TIMEOUT then return false, "no answer from the server" end
        spent = spent + engine.wait(QUEST_POLL_MS)
    end
end

-- What the turn-in still needs, in the client's own terms: every item it
-- consumes must be in the bag with enough quantity for `times` turn-ins, and
-- none may be equipped.
local function turn_in_problem(id, times)
    local data = engine.quests()[id]
    if not data or not data.turnin then return nil end
    local equipped = {}
    for _, row in pairs(engine.inventory.equipped) do
        equipped[row.item_id] = true
    end
    for _, need in ipairs(data.turnin) do
        local have = engine.inventory.lookup(need.item, "bag")
        local name = have and have.name or tostring(need.item)
        local want = need.qty * times
        if not have or (have.qty or 0) < want then
            return "missing " .. name .. ": need " .. want .. ", have " .. (have and have.qty or 0)
        end
        if equipped[need.item] then
            return name .. " is equipped: unequip it before turning the quest in"
        end
    end
    return nil
end

-- A count above one is the client's turn-in stepper, which it offers only for
-- a quest that is neither once-only nor daily, weekly or monthly.
local function turn_in_count_problem(data, times)
    if times == nil then return nil end
    if type(times) ~= "number" or times < 1 or times % 1 ~= 0 then
        return "a turn-in count is a whole number from 1 to " .. MAX_TURN_INS
    end
    if times > MAX_TURN_INS then
        return "the client turns a quest in at most " .. MAX_TURN_INS .. " times"
    end
    if times > 1 and (data.once or data.field ~= nil) then
        return "this quest is turned in one at a time"
    end
    return nil
end

-- A quest chain slot's current value. The host client keeps the packed values
-- the server sent, so ask it first; the engine's mirror can miss an update.
function bot.questValue(slot)
    if slot == nil or slot < 0 then return 0 end
    if is_host() then
        local ok, value = pcall(engine.call, "call", "world.getQuestValue", { slot })
        if ok and type(value) == "number" and value >= 0 then return value end
    end
    return engine.questSlots()[slot] or 0
end

-- Sets a quest chain slot on the host client only (`world.setQuestValue`):
-- no server packet, so a temporarily faked slot never becomes real
-- progress and can just as well be set back. The client world is briefly
-- absent while a map or an external SWF loads after a transfer or a
-- turn-in, and the bridge answers "null owner" for the call then, so
-- retry until the value reads back instead of failing the run on the
-- first try. Answers true, or false and why. A headless account has no
-- client to set and answers true without sending anything.
function bot.setQuestValue(slot, value, timeout)
    if not is_host() then return true end
    local limit = timeout or 15000
    local spent = 0
    local last_err
    while true do
        local called, err = host_call("world.setQuestValue", { slot, value })
        if called and bot.questValue(slot) == value then return true end
        last_err = err or ("client quest slot " .. tostring(slot)
            .. " did not reach " .. tostring(value))
        if spent >= limit then return false, last_err end
        spent = spent + engine.wait(250)
    end
end

function bot.quest(id)
    local q = { id = id }

    function q.data()
        return engine.quests()[id]
    end

    function q.status()
        local data = q.data()
        return data and data.status
    end

    function q.isAccepted()
        return q.status() == "accepted"
    end

    -- Unlocked the way the client decides it: a quest with no slot has no gate,
    -- and a gated one needs its slot to be one short of its value, since a
    -- chain's first quest carries iValue 1 and has to open at zero.
    function q.isUnlocked()
        local data = q.data()
        if not data then return false end
        if data.slot == nil then return true end
        return bot.questValue(data.slot) >= (data.value or 0) - 1
    end

    -- Loads the quest when the account does not have it yet. Returns false and
    -- a reason when the server does not answer.
    function q.ensureKnown()
        if q.data() then return true end
        bot.getQuests({ id })
        local spent = 0
        local since = 0
        while not q.data() do
            if spent >= QUEST_TIMEOUT then
                return false, "quest " .. id .. " did not load"
            end
            local step = engine.wait(QUEST_POLL_MS)
            spent = spent + step
            since = since + step
            if since >= QUEST_RETRY_MS and spent < QUEST_TIMEOUT and not q.data() then
                since = 0
                bot.getQuests({ id })
            end
        end
        return true
    end

    -- Done once the server marks it completed, or once its chain slot has
    -- reached the quest's own value. Loads the quest first, so an unknown
    -- quest reads as not completed.
    function q.isCompleted()
        local known = q.ensureKnown()
        if not known then return false end
        if q.status() == "completed" then return true end
        local data = q.data()
        if not data or not data.slot or data.slot < 0 then return false end
        -- A nil or 0 chain value carries no slot progress: every slot
        -- trivially reaches 0, so the slot alone never completes it.
        if not data.value or data.value <= 0 then return false end
        return bot.questValue(data.slot) >= data.value
    end

    -- Daily, weekly and monthly quests track completion in an objective
    -- achievement bit (sField/iIndex). The engine mirrors the account's
    -- achievement fields and setAchievement replies, so this works headless.
    -- Older engines without achievements fall back to the host client's badge.
    function q.isDailyComplete()
        local data = q.data()
        if not data then
            local known = q.ensureKnown()
            if not known then return false end
            data = q.data()
        end
        local field = data and data.field
        if not field or field == "" then return false end
        if type(data.index) == "number" and type(engine.achievement) == "function" then
            return engine.achievement(field, data.index) == 1
        end
        if not is_host() then return false end
        load_client_quest(id)
        local index = host_get("world.questTree." .. id .. ".iIndex")
        if type(index) ~= "number" then return false end
        local ok, value = pcall(engine.call, "call", "world.getAchievement",
            { field, index })
        return ok and tonumber(value) == 1
    end

    -- Waits for the quest's chain slot to reach its own value. Quests without
    -- a chain slot are already satisfied.
    function q.waitChain(timeout)
        local data = q.data()
        if not data or not data.slot or data.slot < 0 then return true end
        local target = data.value or 0
        if target <= 0 then return true end
        local limit = timeout or CHAIN_TIMEOUT
        local spent = 0
        while bot.questValue(data.slot) < target do
            if spent >= limit then return false end
            spent = spent + bot.wait(100)
        end
        return true
    end

    -- Accepts the quest. A locked quest is refused before anything is sent, and
    -- a refusal from the server comes back as its own reason. Returns false and
    -- a reason instead of raising.
    function q.accept()
        if q.isAccepted() then
            if bot.isLeader() then party_quest_start(id) end
            return true
        end
        local ok, err = q.ensureKnown()
        if not ok then return false, err end
        if not q.isUnlocked() then
            return false, "quest " .. id .. " is not unlocked"
        end
        -- A leader that already finished this quest cannot accept it
        -- again, but quest accounts behind it still need the session:
        -- open it as their helper here, so every script's plain
        -- accept -> gather -> turn-in flow helpers its members the
        -- way a completed quest's turnIn and Shared.completeQuest
        -- already do, instead of refusing the accept and skipping
        -- the quest while the party moves on. With no quest members
        -- (or a repeatable quest) helperSession answers nil and the
        -- accept runs as it always has.
        if bot.isLeader() and q.isCompleted()
            and bot.party.quest.helperSession(id) then
            return true
        end
        local wait = ACCEPT_COOLDOWN - (engine.now() - last_accept)
        if wait > 0 then engine.wait(wait) end
        local reply = quest_reply(id)
        local before = reply and reply.seq or 0
        last_accept = engine.now()
        -- The client marks the quest in progress before sending, so host mode
        -- asks it to send; headless injects and the reply updates state.
        if is_host() then
            load_client_quest(id)
            local called, why = host_call("world.acceptQuest", { id })
            if not called then
                -- The client refused its own action: send the packet anyway so
                -- the quest is accepted, its tracker catching up on the next
                -- getQuests. The reason is logged once per distinct message.
                if why ~= last_accept_warning then
                    last_accept_warning = why
                    engine.log("bot: client acceptQuest failed, sent it directly: " .. why)
                end
                engine.send("acceptQuest", id)
            end
        else
            engine.send("acceptQuest", id)
        end
        local accepted, reason = await_reply(q, before, q.isAccepted)
        -- A lost reply is not a refusal (the turn-in path resends the same
        -- way): the accept may have landed after the wait gave up, or the
        -- client may have dispatched nothing at all. Resend the packet
        -- directly once and wait again; a late first reply still answers
        -- the second wait, and an accepted quest ends it at once.
        if not accepted and reason == "no answer from the server"
            and not q.isAccepted() then
            local retry_wait = ACCEPT_COOLDOWN - (engine.now() - last_accept)
            if retry_wait > 0 then engine.wait(retry_wait) end
            local retry_reply = quest_reply(id)
            local retry_before = retry_reply and retry_reply.seq or 0
            last_accept = engine.now()
            engine.send("acceptQuest", id)
            accepted, reason = await_reply(q, retry_before, q.isAccepted)
        end
        if accepted and bot.isLeader() then party_quest_start(id) end
        return accepted, reason
    end

    -- Turns the quest in, `times` times over (one by default). A quest with
    -- choosable rewards needs a pick: pass a reward's name or item id from its
    -- own choices. A requirement that is short or equipped, or a count the
    -- client would not offer, is refused before anything is sent, and a refusal
    -- from the server comes back as its own reason. Returns false and a reason
    -- instead of raising, so a failed turn-in does not unload the script.
    -- Works as `q:turnIn(choice, times)` and as `q.turnIn(choice, times)`.
    function q.turnIn(first, second, third)
        local choice, times = first, second
        if first == q then choice, times = second, third end
        local status = q.status()
        if status == "completed" then
            -- The host already finished this quest. With quest accounts
            -- behind it, open the shared quest as a helper and wait for
            -- them to finish instead of leaving them without a session.
            -- Repeatable quests get no session and keep the old answer.
            if bot.isLeader() then
                local session = bot.party.quest.helperSession(id, choice, times)
                if session then bot.party.quest.finishHelper(session) end
            end
            return true
        end
        if status ~= "accepted" then
            return false, "quest " .. id .. " is not accepted"
        end
        local choice_id, err = reward_choice(id, choice)
        if not choice_id then return false, err end
        local data = q.data()
        local problem = turn_in_count_problem(data, times) or turn_in_problem(id, times or 1)
        if problem then return false, problem end
        local auto_session
        if bot.isLeader() then
            auto_session = party_quest_turn_in(id, choice_id, times or 1)
        end
        local wait = TURN_IN_COOLDOWN - (engine.now() - last_turn_in)
        if wait > 0 then engine.wait(wait) end
        local reply = quest_reply(id)
        local before = reply and reply.seq or 0
        last_turn_in = engine.now()
        engine.send("tryQuestComplete", id, choice_id, false, times or 1, "wvz")
        local ok, reason = await_reply(q, before, function() return q.status() == "completed" end)
        -- A turn-in the server never answered may still have landed: its
        -- reply batch (ccqr, consumption, rewards) can be lost while the
        -- socket stays up, leaving the mirror believing the quest is
        -- still accepted with its items in the bag, and resending on
        -- that belief loops against a server that already completed it.
        -- Resync the quest first: completed means it landed; still
        -- accepted and ready after a fresh getQuests2 reply means it
        -- did not, so resend once. Bag counts are not resynced (no
        -- mid-session bag reload exists), so a landed turn-in recovered
        -- here can still leave reward counts stale until a relogin.
        if not ok and reason == "no answer from the server" then
            local seq = bot.packetSeq()
            bot.getQuests2({ id })
            local packet = bot.packet("getQuests2", QUEST_TIMEOUT, seq)
            if q.status() == "completed" then
                ok, reason = true, nil
            elseif packet and q.isAccepted() and q.isReady(times) then
                engine.log("bot: quest " .. id
                    .. " turn-in unanswered; resynced, resending once")
                local wait2 = TURN_IN_COOLDOWN - (engine.now() - last_turn_in)
                if wait2 > 0 then engine.wait(wait2) end
                local reply2 = quest_reply(id)
                local before2 = reply2 and reply2.seq or 0
                last_turn_in = engine.now()
                engine.send("tryQuestComplete", id, choice_id, false, times or 1, "wvz")
                ok, reason = await_reply(q, before2,
                    function() return q.status() == "completed" end)
            end
        end
        if auto_session then party_quest_turn_in_done(auto_session, ok) end
        return ok, reason
    end

    -- The client would accept a turn-in right now: the quest is accepted and
    -- its turn-in items are in the bag, unequipped. `times` also checks the
    -- client's turn-in count rule.
    function q.isReady(times)
        if q.status() ~= "accepted" then return false end
        local data = q.data()
        if not data then return false end
        if turn_in_count_problem(data, times) then return false end
        return turn_in_problem(id, times or 1) == nil
    end

    -- What a turn-in still lacks, or nil when the items are ready.
    function q.turnInProblem(times)
        return turn_in_problem(id, times or 1)
    end

    -- How many turn-ins the bag currently supports, capped by the client's
    -- stepper and the quest's once-only rules.
    function q.maxTurnIns()
        if q.status() ~= "accepted" then return 0 end
        local data = q.data()
        if not data or not data.turnin or #data.turnin == 0 then return 0 end
        local equipped = {}
        for _, row in pairs(engine.inventory.equipped or {}) do
            equipped[row.item_id] = true
        end
        local times
        for _, need in ipairs(data.turnin) do
            local row = engine.inventory.lookup(need.item, "bag")
            local sets = 0
            if row and not equipped[need.item] and (need.qty or 0) > 0 then
                sets = math.floor((row.qty or 0) / need.qty)
            end
            if not times or sets < times then times = sets end
        end
        times = times or 0
        if data.once or data.field ~= nil then times = math.min(times, 1) end
        return math.min(times, MAX_TURN_INS)
    end

    -- The reward a turn-in picks, by its item id. With no preference the first
    -- choice wins; a preference matching a reward that needs no pick
    -- (itemsS, itemsR or itemsrand) still picks a choice when the quest
    -- has choices. Returns nil and a reason when a preference matches
    -- neither.
    function q.rewardChoice(prefer)
        local data = q.data()
        local rewards = data and data.reward_items or {}
        local choices = rewards.itemsC or {}
        local function match(rows)
            for _, row in ipairs(rows) do
                if row.item_id == prefer
                    or (row.name and prefer ~= nil
                        and row.name:lower() == tostring(prefer):lower()) then
                    return row
                end
            end
        end
        if prefer ~= nil then
            local hit = match(choices)
            if hit then return hit.item_id end
            for _, kind in ipairs({ "itemsS", "itemsR", "itemsrand" }) do
                if match(rewards[kind] or {}) then
                    if #choices > 0 then return choices[1].item_id end
                    return nil
                end
            end
            if #choices > 0 then
                return nil, tostring(prefer) .. " is not a reward choice of quest "
                    .. tostring(id)
            end
            return nil
        end
        if #choices > 0 then return choices[1].item_id end
        return nil
    end

    return q
end

-- Reputation

-- Cumulative rep at which each rank starts, ranks 1 to 10.
local REP_RANK_REP = { 0, 900, 3600, 10000, 22500, 44100, 78400, 129600, 202500, 302500 }

-- One faction's standing: { rep, rank, remaining }. rep is the server's
-- cumulative total; rank is 0 when the faction is not in the known list;
-- remaining is the rep still needed for the next rank (0 at rank 10).
function bot.faction(name)
    local factions = engine.inventory.factions
    local rep = factions[name]
    if rep == nil then
        local wanted = tostring(name):lower()
        for faction_name, value in pairs(factions) do
            if faction_name:lower() == wanted then rep = value end
        end
    end
    if rep == nil then
        return { rep = 0, rank = 0, remaining = 0 }
    end
    local rank = 1
    for next_rank, needed in ipairs(REP_RANK_REP) do
        if rep >= needed then rank = next_rank end
    end
    return {
        rep = rep,
        rank = rank,
        remaining = rank < 10 and REP_RANK_REP[rank + 1] - rep or 0,
    }
end

-- Packets

-- Extension packets the engine keeps for the commands it does not model, all
-- of them when `limit` is missing. Each row is { seq, cmd, ok, msg, body }.
function bot.packets(limit)
    return engine.packets(limit)
end

-- The newest packet sequence number seen, so a script can wait for an answer
-- to something it is about to send.
function bot.packetSeq()
    local newest = 0
    for _, packet in ipairs(engine.packets(0)) do
        if packet.seq > newest then newest = packet.seq end
    end
    return newest
end

-- Waits for the next packet with this command, newer than `after` (which
-- defaults to the newest one now). Answers the packet, or nil and a reason.
-- A timeout of 0 asks once, which is how a loop polls for an error while it
-- waits for something else.
function bot.packet(cmd, timeout, after)
    local wanted = tostring(cmd):lower()
    local since = after or bot.packetSeq()
    local spent = 0
    timeout = timeout or 5000
    while true do
        for _, packet in ipairs(engine.packets(0)) do
            if packet.seq > since and tostring(packet.cmd):lower() == wanted then
                return packet
            end
        end
        if spent >= timeout then break end
        spent = spent + engine.wait(100)
    end
    return nil, "no " .. tostring(cmd) .. " packet within " .. timeout .. " ms"
end

-- Movement

local function sameMap(a, b)
    return a ~= nil and b ~= nil and a:lower() == b:lower()
end

-- The client locks joins for 3 s (world.lock.tfer); pace ourselves too so a
-- headless run does not hammer the server.
local JOIN_COOLDOWN = 3000
local JOIN_ATTEMPTS = 3
local ENTRY_CELL = "Enter"
local ENTRY_PAD = "Spawn"
local last_join = -JOIN_COOLDOWN

-- ALWAYS PRIVATE ROOM: joins go to <map>-<5 digits> instead of the public
-- room. One number per run, so leaving and re-entering a map returns to the
-- same room.
local private_room = nil
-- Set only when a private join fails and join_map rotates to a fresh
-- suffix (that instance may be wedged or full, and every retry with
-- the run's one number would hit it again). Overrides the engine's
-- party number for this VM from then on; followers join the host's
-- exact area either way.
local private_room_override = nil

local function private_area(map)
    if not (MINERVA and MINERVA.privateRoom) then return map end
    -- One number for the whole party when the engine hands one down, so
    -- every account joins the same private instance; per-run otherwise.
    local engine_room = MINERVA.privateRoomNum
    if engine_room == "" then engine_room = nil end
    private_room = private_room_override or engine_room or private_room
        or tostring(math.random(10000, 99999))
    return map .. "-" .. private_room
end

-- INFINITE RANGE is applied by the app, not by scripts: host only.

local function join_ready_in()
    if is_host() then
        local lock = host_get("world.lock.tfer")
        if lock then
            return math.max(0, (lock.cd or 0) - (engine.now() - (lock.ts or 0)))
        end
    end
    return math.max(0, JOIN_COOLDOWN - (engine.now() - last_join))
end

function bot.move(cell, pad, timeout, cancel)
    local ok, resolved = false, nil
    if type(engine.resolvePad) == "function" then
        -- Load the map even when a pad came from elsewhere, so the new cell's
        -- pad point is known before the position report can be used.
        ok, resolved = pcall(engine.resolvePad, cell, pad)
    end
    if pad == nil then
        pad = ok and resolved or ""
    end
    -- A cutscene cell can leave the avatar object null while the client
    -- settles, and world.moveToCell then throws (#1009) instead of moving.
    -- Wait the cutscene out, guard the call, and retry it in the wait loop
    -- below instead of letting the error kill the run.
    local function try_move()
        if is_host() then
            pause_for_cutscene()
            host_cell_at = nil
            host_call("world.moveToCell", { cell, pad })
        else
            engine.send("moveToCell", cell, pad)
        end
    end
    try_move()
    local spent = 0
    timeout = timeout or 5000
    local retry_in = 500
    while bot.cell() ~= cell do
        if cancel and cancel() then return false end
        if spent >= timeout then return false end
        local stepped = engine.wait(100)
        spent = spent + stepped
        if is_host() then
            retry_in = retry_in - stepped
            if retry_in <= 0 then
                try_move()
                retry_in = 500
            end
        end
    end
    return true
end

local function resolved_pad(cell, requested)
    local ok, resolved = pcall(engine.resolvePad, cell, requested)
    return ok and resolved or nil
end

local travel_combat = {}

-- The host client briefly drops `world` while a map or an external SWF loads
-- (and keeps it null while the game sits on the login screen), so the bridge
-- answers "null owner for world.<name>" instead of a refusal. Waiting that
-- out lets a run pause and resume instead of ending.
function travel_combat.world_absent(err)
    local text = tostring(err or ""):lower()
    return text:find("null owner for world.", 1, true) ~= nil
        or text:find("null before ", 1, true) ~= nil
        or text:find("world not loaded", 1, true) ~= nil
        or text:find("game not loaded", 1, true) ~= nil
end

function travel_combat.host_world_call(path, args, label, note, cancel)
    note = note or engine.log
    local ok, err = host_call(path, args)
    if ok or not travel_combat.world_absent(err) then return ok, err end
    note(label .. ": waiting for the client world (" .. tostring(err) .. ")")
    while true do
        if cancel and cancel() then return false, err end
        engine.wait(250)
        ok, err = host_call(path, args)
        if ok or not travel_combat.world_absent(err) then break end
    end
    if ok then note(label .. ": client world is back") end
    return ok, err
end

function travel_combat.cancel()
    if not is_host() then return end
    host_call("world.cancelAutoAttack", {})
    host_call("world.cancelTarget", {})
end

function travel_combat.state()
    local state = engine.player.state
    if state ~= nil then return state end
    if is_host() then return host_get("world.myAvatar.dataLeaf.intState") end
end

function travel_combat.monster_in_cell(current)
    for _, monster in pairs(engine.monsters()) do
        if monster.alive and monster.cell == current then return true end
    end
    return false
end

function travel_combat.monster_targeting_me(current)
    local me = engine.player.name and tostring(engine.player.name):lower() or nil
    local my_id
    for _, account in ipairs(engine.party()) do
        if account.name and me and account.name:lower() == me then
            my_id = account.ent_id
            break
        end
    end
    if not me and not my_id then return false end
    for _, monster in pairs(engine.monsters()) do
        if monster.alive and monster.cell == current then
            for _, target in ipairs(monster.targets or {}) do
                if me and tostring(target):lower() == me then return true end
                local id = tonumber(target)
                if my_id and id and id == my_id then return true end
            end
        end
    end
    return false
end

function travel_combat.needed()
    if travel_combat.state() == 2 then return true end
    if engine.player.target ~= nil then return true end
    local current = bot.cell()
    if current == nil then return false end
    if is_host() then return travel_combat.monster_in_cell(current) end
    return travel_combat.monster_targeting_me(current)
end

-- The server blocks a transfer while this account is still fighting. Moving
-- to the current cell makes the client drop its target and combat, and the
-- server treats the move as leaving the fight. Host keeps the reference two
-- jumps and settle wait; headless sends one jump and waits only until the
-- server drops combat state or target.
function travel_combat.jump_in_place()
    local current = bot.cell()
    if current == nil then return end
    local pad = engine.player.pad
    if is_host() then
        local host_pad = host_get("world.strPad")
        if type(host_pad) == "string" and host_pad ~= "" then pad = host_pad end
    end
    if pad == nil then pad = resolved_pad(current, nil) or ENTRY_PAD end
    if is_host() then
        for _ = 1, 2 do
            pcall(bot.move, current, pad, 1500)
            engine.wait(300)
        end
        engine.wait(1200)
        return
    end
    pcall(bot.move, current, pad, 1000)
    local spent = 0
    while spent < 1000 do
        spent = spent + engine.wait(100)
        if travel_combat.state() ~= 2 and not travel_combat.monster_targeting_me(current) then
            return
        end
    end
end

local function leave_combat_before_travel()
    travel_combat.cancel()
    if not travel_combat.needed() then return end
    travel_combat.jump_in_place()
end

local walking = { step = 24, packet_ms = 100, default_speed = 8 }

function walking.speed()
    if walking.override ~= nil then return walking.override end
    if type(engine.cellSpeed) ~= "function" then return walking.default_speed end
    local ok, speed = pcall(engine.cellSpeed)
    if ok and type(speed) == "number" and speed > 0 and speed < math.huge then
        return speed
    end
    return walking.default_speed
end

function walking.stride(speed)
    if speed <= walking.default_speed then return walking.step end
    return math.ceil(walking.step * speed / walking.default_speed)
end

function walking.interval(speed)
    if speed >= walking.default_speed then return walking.packet_ms end
    return math.ceil(walking.packet_ms * walking.default_speed / speed)
end

function walking.sync_host(speed)
    if not is_host() then return true end
    return (pcall(engine.call, "set", "world.WALKSPEED", speed))
end

-- Reads the effective walk speed: override, else the cell map speed, else 8.
-- A positive number overrides normal walking for bot.walk and followers; 0
-- clears back to the cell speed. Host mode also pushes it into world.WALKSPEED.
-- PvP transfers keep their server-validated fixed speed.
function bot.walkSpeed(speed)
    if speed == nil then return walking.speed() end
    if speed == 0 then
        walking.override = nil
    elseif type(speed) ~= "number" or speed ~= speed or speed < 0
        or speed == math.huge then
        error("walkSpeed takes a positive number, or 0 for the cell speed", 2)
    else
        walking.override = speed
    end
    local effective = walking.speed()
    if is_host() then walking.sync_host(effective) end
    return effective
end

function walking.path(x, y, snap)
    if type(engine.path) ~= "function" then return nil end
    local ok, path = pcall(engine.path, x, y, snap)
    if ok and type(path) == "table" and #path > 0 then return path end
end

function walking.steps(path, startX, startY, stride)
    stride = stride or walking.step
    local steps = {}
    local fromX, fromY = startX, startY
    for _, point in ipairs(path) do
        if type(point) == "table" and type(point.x) == "number" and type(point.y) == "number" then
            local dx, dy = point.x - fromX, point.y - fromY
            local distance = math.sqrt(dx * dx + dy * dy)
            if distance > 0 then
                local count = math.max(1, math.ceil(distance / stride))
                for i = 1, count do
                    local fraction = i / count
                    local stepX = math.floor(fromX + dx * fraction + 0.5)
                    local stepY = math.floor(fromY + dy * fraction + 0.5)
                    local last = steps[#steps]
                    if not last or last.x ~= stepX or last.y ~= stepY then
                        steps[#steps + 1] = { x = stepX, y = stepY }
                    end
                end
            end
            fromX, fromY = point.x, point.y
        end
    end
    return steps
end

-- Walks to a point inside the current cell, as opposed to bot.move,
-- which jumps cell to cell. Host mode asks the client to walk, so its
-- own pathing round the cell props does the rest. Headless follows the
-- map cell's route at the cell's walk speed, falling back to a straight
-- line when the map has no route to give. Answers true when the walk
-- lands within a few pixels, false on timeout.
function bot.walk(x, y, timeout)
    timeout = timeout or 5000
    local function arrived()
        local px, py = engine.player.x, engine.player.y
        return px ~= nil and py ~= nil and math.abs(px - x) <= 3 and math.abs(py - y) <= 3
    end
    if arrived() then return true end
    if is_host() then
        if walking.override ~= nil then walking.sync_host(walking.override) end
        host_call("world.walkToPoint", { x, y })
    else
        local startX, startY = engine.player.x, engine.player.y
        if startX == nil or startY == nil then return false end
        local speed = walking.speed()
        local stride = walking.stride(speed)
        local path = walking.path(x, y, false)
        local steps = path and walking.steps(path, startX, startY, stride) or {}
        if #steps == 0 then
            steps = walking.steps({ { x = x, y = y } }, startX, startY, stride)
        end
        local interval = walking.interval(speed)
        for i, point in ipairs(steps) do
            engine.send("mv", point.x, point.y, speed)
            if arrived() then return true end
            if i < #steps then engine.wait(interval) end
        end
    end
    local spent = 0
    while spent < timeout do
        if arrived() then return true end
        spent = spent + engine.wait(100)
    end
    return arrived()
end

local function join_arrived(area, map, before)
    -- A private join of the map we are already in keeps the map name;
    -- wait for the room itself to change. Already standing in the
    -- target area also counts: a slow transfer can land after the
    -- previous attempt timed out, and the retry's gotoTown to the
    -- current area is then a no-op, so the area never changes again.
    return sameMap(engine.player.map, map)
        and (area == map or sameMap(engine.player.area, area)
            or not sameMap(engine.player.area, before))
end

local travel_warning = {}

function travel_warning.seq()
    local warning = engine.player.warning
    return (type(warning) == "table" and tonumber(warning.seq)) or 0
end

function travel_warning.fresh(before)
    local warning = engine.player.warning
    if type(warning) == "table" and tonumber(warning.seq) ~= before
        and type(warning.msg) == "string" and warning.msg ~= "" then
        return warning.msg
    end
end

function travel_warning.permanent(msg)
    local lower = msg:lower()
    if lower:find("combat", 1, true) or lower:find("wait", 1, true) then
        return false
    end
    -- "Full" alone also matches item-stack warnings ("Already have a full
    -- stack of that item") that land during a join wait and say nothing
    -- about the room, so only the room-full phrasings count as permanent.
    return lower:find("room is full", 1, true) ~= nil
        or lower:find("area is full", 1, true) ~= nil
        or lower:find("instance is full", 1, true) ~= nil
        or lower:find("locked", 1, true) ~= nil
        or lower:find("level", 1, true) ~= nil
        or lower:find("member", 1, true) ~= nil
        or lower:find("upgrade", 1, true) ~= nil
        or lower:find("not exist", 1, true) ~= nil
        or lower:find("must complete", 1, true) ~= nil
        or lower:find("not allowed", 1, true) ~= nil
end

local function join_area(area, map, note, cell, pad, cancel)
    note = note or engine.log
    local initial_cell = (type(cell) == "string" and cell ~= "") and cell or ENTRY_CELL
    local initial_pad = (type(pad) == "string" and pad ~= "") and pad or ENTRY_PAD
    local last_warning
    for attempt = 1, JOIN_ATTEMPTS do
        if cancel and cancel() then return false end
        local use_cell = attempt == 1 and initial_cell or ENTRY_CELL
        local use_pad = attempt == 1 and initial_pad or ENTRY_PAD
        local wait = join_ready_in()
        while wait > 0 do
            if cancel and cancel() then return false end
            engine.wait(math.min(100, wait))
            wait = join_ready_in()
        end
        if cancel and cancel() then return false end
        leave_combat_before_travel()
        if cancel and cancel() then return false end
        last_join = engine.now()
        local before = engine.player.area
        local warn_before = travel_warning.seq()
        -- Enter/Spawn is the client's normal entry; an empty cell joins at the
        -- server's default and can land centered. Direct cell/pad joins are
        -- used on the first attempt when known and fall back to Enter/Spawn.
        if is_host() then
            local ok, err = travel_combat.host_world_call("world.gotoTown",
                { area, use_cell, use_pad }, "travel " .. area, note, cancel)
            if not ok then
                note("travel " .. area .. ": client refused: " .. tostring(err))
            end
        else
            engine.send("cmd", "tfer", engine.player.name, area, use_cell, use_pad)
        end
        local spent = 0
        local warning
        while spent < 20000 and not join_arrived(area, map, before) do
            if cancel and cancel() then return false end
            warning = travel_warning.fresh(warn_before)
            if warning then break end
            spent = spent + engine.wait(100)
        end
        if join_arrived(area, map, before) then
            note("travel " .. area .. ": joined, waiting for the room")
            return true
        end
        if cancel and cancel() then return false end
        if warning then
            last_warning = warning
            note("travel " .. area .. ": refused: " .. warning)
            if travel_warning.permanent(warning)
                and (use_cell == ENTRY_CELL or attempt >= JOIN_ATTEMPTS) then
                break
            end
        end
        if attempt < JOIN_ATTEMPTS then
            note("travel " .. area .. ": join failed, retrying ("
                .. tostring(attempt + 1) .. "/" .. tostring(JOIN_ATTEMPTS) .. ")")
            engine.wait(250)
        end
    end
    local reason = "travel " .. area .. ": could not join"
        .. (last_warning and (": " .. last_warning) or "")
    note(reason)
    error(reason, 0)
end

local function join_map(map)
    local area = private_area(map)
    local ok, err = pcall(join_area, area, map)
    if ok then return true end
    -- A wedged or full private instance refuses every retry under the
    -- run's one number, so every later travel to that map fails too.
    -- Rotate to a fresh suffix and keep it for the run;
    -- permanent refusals (locked, member-only, no such map) keep the
    -- original error instead of burning another join cycle.
    if MINERVA and MINERVA.privateRoom and area ~= map
        and not (err and travel_warning.permanent(tostring(err))) then
        private_room_override = tostring(math.random(10000, 99999))
        private_room = private_room_override
        engine.log("travel " .. area .. ": private room did not join, "
            .. "retrying in " .. map .. "-" .. private_room_override)
        return join_area(map .. "-" .. private_room_override, map)
    end
    error(err, 0)
end

-- The map name arrives with moveToArea before the client has processed the
-- room, and its mapEntered flag can still be true from the room it is leaving.
-- Host mode waits for both the client's area name and its loaded flag, so a
-- walk cannot be overwritten by the client's own entry move.
local function wait_map_entered()
    if not is_host() then return end
    local spent = 0
    while true do
        local area = engine.player.area
        local host_area = host_get("world.strAreaName")
        if area ~= nil and host_area == area
            and host_get("world.mapEntered") == true then
            break
        end
        if spent >= 15000 then return end
        spent = spent + engine.wait(250)
    end
    host_cell_at = nil
    engine.log("travel: room entered after " .. spent .. " ms")
end

-- The pad for a cell, waiting for the map's SWF when it is not here yet. A
-- cell can genuinely have no pad (a cutscene blank), which reads the same as a
-- map that has not loaded; another cell's pad tells the two apart. Only then
-- does an empty pad fall through, because a pad that is not a child of the
-- target frame drops the avatar at stage center. Answers nil when the map
-- still is not here, so a cell the walk cannot prepare is skipped instead of
-- ending the script.
local function cell_pad(cell)
    local spent = 0
    while true do
        local pad = resolved_pad(cell, nil)
        if pad ~= nil then return pad end
        if resolved_pad(ENTRY_CELL, nil) ~= nil then return "" end
        if spent >= 15000 then return nil end
        spent = spent + engine.wait(250)
    end
end

-- Enters a cell of the area we are in, or of one a transfer can reach.
-- Walking is cheap when the cell allows it; locked boss cells only open to a
-- transfer, which is also how a join gets there. walk_ms is how long to give
-- the walk before treating the cell as locked, and note replaces the log for
-- a caller that retries and would otherwise repeat the same lines.
local function enter_cell(area, cell, pad, walk_ms, note, cancel)
    note = note or engine.log
    if not cell or bot.cell() == cell then
        return true
    end
    if not pad then
        -- The pad for a cell only resolves once the map's SWF is here.
        pad = cell_pad(cell)
        if pad == nil then
            note("entering " .. cell .. ": map not loaded, no pad to use")
            return false
        end
    end
    if cancel and cancel() then return false end
    note("entering " .. cell .. " on pad " .. tostring(pad))
    if bot.move(cell, pad, walk_ms or 2000, cancel) then
        return true
    end
    -- A pad the frame does not have is refused silently, above all
    -- headless (the server validates the pad name on moveToCell);
    -- retry once on the pad the map SWF actually gives the cell.
    local resolved = resolved_pad(cell, nil)
    if resolved and resolved ~= pad then
        note("entering " .. cell .. ": pad " .. tostring(pad)
            .. " refused, retrying on " .. tostring(resolved))
        if bot.move(cell, resolved, walk_ms or 2000, cancel) then
            return true
        end
    end
    if resolved then pad = resolved end
    if cancel and cancel() then return false end
    note("entering " .. cell .. ": walk refused, transferring")
    local wait = join_ready_in()
    while wait > 0 do
        if cancel and cancel() then return false end
        engine.wait(math.min(100, wait))
        wait = join_ready_in()
    end
    if cancel and cancel() then return false end
    last_join = engine.now()
    local warn_before = travel_warning.seq()
    if is_host() then
        -- Same cutscene hazard as bot.move: guard the call so a null
        -- avatar mid-cutscene cannot kill the run; the wait below then
        -- simply times out and the caller retries the travel.
        pause_for_cutscene()
        travel_combat.host_world_call("world.gotoTown", { area, cell, pad },
            "entering " .. cell, note, cancel)
    else
        engine.send("cmd", "tfer", engine.player.name, area, cell, pad)
    end
    local spent = 0
    local sawAlreadyIn = false
    while spent < 10000 and bot.cell() ~= cell do
        if cancel and cancel() then return false end
        local warning = travel_warning.fresh(warn_before)
        -- A transfer to the area just joined is refused as "already in
        -- room", but the join already placed the avatar there; only the
        -- client frame lags while the map SWF loads. Keep waiting for
        -- the frame instead of failing the entry on that warning.
        local already_in = warning
            and warning:lower():find("already in", 1, true)
            and tostring(engine.player.area):lower():gsub("-%d+$", "")
                == tostring(area):lower():gsub("-%d+$", "")
        if already_in then sawAlreadyIn = true end
        if warning and not already_in then
            note("entering " .. cell .. ": refused: " .. warning)
            return false
        end
        spent = spent + engine.wait(100)
    end
    if sawAlreadyIn and bot.cell() ~= cell then
        -- Hub maps (beehive, tercessuinotlim) spawn into a transfer
        -- frame the walk and the transfer both refuse; the cell
        -- switch only lands on a patient moveToCell once the frame
        -- answers. Locked cells never reach here (their transfer
        -- succeeds above), so this costs them nothing.
        note("entering " .. cell .. ": transfer refused as already "
            .. "in room; long move retry")
        return bot.move(cell, pad, 45000, cancel)
    end
    return bot.cell() == cell
end

-- Travels to one exact area, room suffix included, whatever the private
-- room switch says. Grimoire joins name their room per command, so the
-- interpreter needs the area as written instead of the run's own number.
function bot.travelExact(area, cell, pad)
    local map = area:match("^(.-)-%d+$") or area
    if not sameMap(engine.player.area, area) then
        join_area(area, map)
        wait_map_entered()
    end
    return enter_cell(area, cell, pad)
end

function bot.privateArea(map)
    return private_area(map)
end

function bot.inArea(map)
    local area = private_area(map)
    return sameMap(engine.player.map, map)
        and (area == map or sameMap(engine.player.area, area))
end

-- Clears combat and waits out the client's transfer lock before a raw
-- transfer packet, which the server refuses while the account is fighting.
function bot.prepareTransfer()
    leave_combat_before_travel()
    local wait = join_ready_in()
    if wait > 0 then engine.wait(wait) end
end

-- Joins at the entry cell the server expects, for maps whose normal
-- Enter/Spawn entry is not enough.
function bot.joinArea(map, cell, pad)
    cell = cell or ENTRY_CELL
    pad = pad or ENTRY_PAD
    if not bot.inArea(map) then
        join_area(private_area(map), map, nil, cell, pad)
        wait_map_entered()
    end
    -- Recompute after the join: a rotated private suffix (join_map)
    -- would leave the pre-join area stale for enter_cell's transfer.
    return enter_cell(private_area(map), cell, pad)
end

function bot.travel(map, cell, pad)
    if not bot.inArea(map) then
        -- Join the map alone: a cell without its pad drops the avatar at
        -- stage center, which is often clipped.
        join_map(map)
        wait_map_entered()
    end
    return enter_cell(private_area(map), cell, pad)
end

-- Following the host, steered by the account's live role (`engine.role()`,
-- which can change mid-run). A follow account mirrors the host's map, cell,
-- and pad and then walks toward the host inside the cell; a quest account
-- runs its own script and only follows map changes, so the script keeps
-- owning cells and combat within a map; a solo account follows nobody. The
-- check rides every engine.wait tick (see the wait wrapper below), guarded
-- against re-entering from travel's own waits.
local following = false

-- Set while this account has local work for the active party phase. The wait
-- wrapper calls bot.follow on every tick, so a phase module that travels or
-- shops must hold following until its step reports ready.
local party_preparing = false

-- True while this account is part of a phase that has shared work for the
-- host. Quest-role members may help with party attacks only in this state.
local party_help_phase = false

-- Casting and following pause while a reaction resolves; one script runs at a
-- time, so a single hold is enough.
local hold_until = 0

local function host_row()
    for _, account in ipairs(engine.party()) do
        if bot.rowIsLeader(account) then return account end
    end
end

-- A send that fails repeats on every tick while the connection is down, so
-- each distinct message is logged once instead of filling the console. An
-- error carries a traceback that changes with the call site, so only its first
-- line is kept.
local last_send_error

local function note_send_error(what, err)
    local message = what .. ": " .. tostring(err):match("^[^\n]*")
    if message == last_send_error then return end
    last_send_error = message
    engine.log(message)
end

-- A follower that cannot reach the host's room or cell retries on every tick,
-- so its notes are logged once per target instead of repeating the same two
-- lines into the party logs for as long as it is stuck.
local follow_target
local follow_notes = {}

local function follow_note(message)
    if follow_notes[message] then return end
    follow_notes[message] = true
    engine.log(message)
end

local follower = {
    ring_min = 26,
    ring_max = 44,
    leash = 55,
    arrive = 12,
    repath_ms = 400,
    fidget_min_ms = 15000,
    fidget_max_ms = 30000,
    retry_ms = 500,
    settle_ms = 150,
    entry_hold_ms = 3000,
    fps = 24,
    index = 1,
    next_at = 0,
    last_send_at = 0,
    retry_at = 0,
}

function follower.scale()
    if type(engine.cellScale) ~= "function" then return 1.0 end
    local ok, scale = pcall(engine.cellScale)
    if ok and type(scale) == "number" and scale > 0 then
        if scale < 0.4 then return 0.4 end
        if scale > 2.5 then return 2.5 end
        return scale
    end
    return 1.0
end

function follower.clear()
    follower.path = nil
    follower.index = 1
end

function follower.clear_target()
    follower.target_x = nil
    follower.target_y = nil
    follower.target_host_x = nil
    follower.target_host_y = nil
    follower.target_cell = nil
    follower.target_area = nil
    follower.fidget_at = nil
    follower.settled = false
end

function follower.clear_interp()
    follower.pos_x = nil
    follower.pos_y = nil
    follower.seg_from_x = nil
    follower.seg_from_y = nil
    follower.seg_to_x = nil
    follower.seg_to_y = nil
    follower.seg_start_at = nil
    follower.seg_dur_ms = nil
    follower.seen_px = nil
    follower.seen_py = nil
    follower.pos_cell = nil
    follower.pos_area = nil
end

function follower.reset_pos()
    follower.clear_interp()
    follower.clear_target()
end

-- Deterministic random-sized personal ring radius for an account in the
-- current room/cell, so every party member agrees on everyone's bubble size
-- (including the host's) without extra coordination.
function follower.ring_radius(name, area, cell, scale)
    local key = tostring(name or ""):lower() .. "|" .. tostring(area or "")
        .. "|" .. tostring(cell or "")
    local hash = 5381
    for i = 1, #key do
        hash = (hash * 33 + key:byte(i)) % 2147483647
    end
    local frac = (hash % 1000) / 999
    return (follower.ring_min + frac * (follower.ring_max - follower.ring_min)) * scale
end

-- Other online party members (including the host) standing in this cell,
-- each carrying its own personal ring radius.
function follower.other_rings(host, area, cell, scale)
    local me = tostring(engine.player.name or ""):lower()
    local others = {}
    for _, account in ipairs(engine.party()) do
        if account.online and account.name and tostring(account.name):lower() ~= me
            and account.cell == cell and sameMap(account.area, area)
            and account.x ~= nil and account.y ~= nil then
            others[#others + 1] = {
                x = account.x,
                y = account.y,
                r = follower.ring_radius(account.name, area, cell, scale),
                is_host = bot.rowIsLeader(account),
            }
        end
    end
    if #others == 0 and host and host.x ~= nil and host.y ~= nil then
        others[1] = {
            x = host.x,
            y = host.y,
            r = follower.ring_radius(host.name, area, cell, scale),
            is_host = true,
        }
    end
    return others
end

function follower.collides(x, y, my_r, others)
    local worst = 0
    for _, other in ipairs(others) do
        local dist = math.sqrt((x - other.x) ^ 2 + (y - other.y) ^ 2)
        local overlap = (my_r + other.r) - dist
        if overlap > worst then worst = overlap end
    end
    return worst
end

-- Picks a random spot near the host whose personal ring does not overlap any
-- other party member's ring (including the host's), scaled by avatar scale.
function follower.pick_target(host, my_r, others, scale)
    local host_r = follower.ring_radius(host.name, host.area, host.cell, scale)
    local min_dist = my_r + host_r
    local max_dist = min_dist + follower.leash * scale
    local best_x, best_y, best_overlap = nil, nil, math.huge
    for attempt = 1, 24 do
        local angle = math.random() * math.pi * 2
        local extra = attempt > 12 and (attempt - 12) * 8 * scale or 0
        local radius = min_dist + math.random() * (max_dist - min_dist + extra)
        local cx = math.max(20, math.min(940, math.floor(host.x + math.cos(angle) * radius + 0.5)))
        local cy = math.max(20, math.min(530, math.floor(host.y + math.sin(angle) * radius + 0.5)))
        local overlap = follower.collides(cx, cy, my_r, others)
        if overlap <= 0 then return cx, cy end
        if overlap < best_overlap then
            best_x, best_y, best_overlap = cx, cy, overlap
        end
    end
    if best_x then return best_x, best_y end
    local fallback_angle = math.random() * math.pi * 2
    return math.floor(host.x + math.cos(fallback_angle) * min_dist + 0.5),
        math.floor(host.y + math.sin(fallback_angle) * min_dist + 0.5)
end

function follower.pos(raw_x, raw_y, cell, area, now)
    if follower.pos_cell ~= cell or follower.pos_area ~= area
        or raw_x ~= follower.seen_px or raw_y ~= follower.seen_py then
        -- Keep the chosen ring target when the engine reports a fresher
        -- position (e.g. from uotls or pad resolution); only drop local
        -- interpolation so the follower parks once it arrives.
        follower.clear_interp()
        return raw_x, raw_y
    end
    if follower.seg_from_x ~= nil and follower.seg_dur_ms ~= nil and follower.seg_dur_ms > 0 then
        local t = (now - follower.seg_start_at) / follower.seg_dur_ms
        if t < 0 then t = 0 elseif t > 1 then t = 1 end
        return math.floor(follower.seg_from_x + (follower.seg_to_x - follower.seg_from_x) * t + 0.5),
            math.floor(follower.seg_from_y + (follower.seg_to_y - follower.seg_from_y) * t + 0.5)
    end
    if follower.pos_x ~= nil and follower.pos_y ~= nil then
        return follower.pos_x, follower.pos_y
    end
    return raw_x, raw_y
end

-- Reduces a corner path to the straight-line waypoints to send via mv.
-- Sending one mv per straight segment lets the client animate smoothly
-- and avoids AQW's server-side mv burst drop (5 packets then silent drops).
function follower.waypoints(path, px, py)
    local points = {}
    local last_x, last_y = px, py
    for _, point in ipairs(path) do
        if type(point) == "table" and type(point.x) == "number" and type(point.y) == "number" then
            local x = math.floor(point.x + 0.5)
            local y = math.floor(point.y + 0.5)
            local dx, dy = x - last_x, y - last_y
            if math.sqrt(dx * dx + dy * dy) > 4 then
                points[#points + 1] = { x = x, y = y }
                last_x, last_y = x, y
            end
        end
    end
    return points
end

function follower.step(host)
    local player = engine.player
    local raw_x, raw_y = player.x, player.y
    local hx, hy = host.x, host.y
    local cell, area = player.cell, player.area
    if raw_x == nil or raw_y == nil or hx == nil or hy == nil
        or cell == nil or cell ~= host.cell then
        follower.clear()
        follower.reset_pos()
        return false
    end
    local now = engine.now()
    local scale = follower.scale()
    local px, py = follower.pos(raw_x, raw_y, cell, area, now)
    if follower.path and (follower.cell ~= cell or follower.area ~= area) then
        follower.clear()
    end
    if follower.target_cell ~= cell or follower.target_area ~= area then
        follower.clear()
        follower.clear_target()
    end
    local my_r = follower.ring_radius(player.name, area, cell, scale)
    local host_r = follower.ring_radius(host.name, area, cell, scale)
    local others = follower.other_rings(host, area, cell, scale)
    local max_host_dist = my_r + host_r + follower.leash * scale
    local to_host = math.sqrt((hx - px) ^ 2 + (hy - py) ^ 2)
    local overlapping = follower.collides(px, py, my_r, others) > 0
    local host_too_far = follower.target_host_x ~= nil
        and math.sqrt((hx - follower.target_host_x) ^ 2 + (hy - follower.target_host_y) ^ 2)
            > follower.leash * scale
    local target_overlap = follower.target_x ~= nil
        and follower.collides(follower.target_x, follower.target_y, my_r, others) > 0
    local need_retarget = follower.target_x ~= nil and (
        host_too_far
        or (not follower.path and overlapping and not follower.settled)
        or (follower.path and target_overlap)
    )
    if need_retarget then
        if follower.path and now - follower.last_send_at < follower.repath_ms then
            return false
        end
        follower.clear()
        follower.clear_target()
    elseif follower.path and now < follower.next_at then
        return false
    elseif follower.path and follower.index > #follower.path then
        follower.clear()
    end
    local arrive = math.max(8, follower.arrive * scale)
    if not follower.path then
        if follower.target_x ~= nil and follower.target_y ~= nil then
            local to_target = math.sqrt((follower.target_x - px) ^ 2 + (follower.target_y - py) ^ 2)
            if to_target <= arrive then
                follower.settled = true
                if to_host <= max_host_dist and not overlapping then
                    if follower.fidget_at == nil then
                        follower.fidget_at = now + math.random(follower.fidget_min_ms, follower.fidget_max_ms)
                        return false
                    end
                    if now < follower.fidget_at then return false end
                    follower.clear_target()
                else
                    follower.clear_target()
                end
            end
        end
        if now < follower.retry_at then return false end
        if now - follower.last_send_at < follower.repath_ms then return false end
        local tx, ty = follower.target_x, follower.target_y
        if tx == nil or ty == nil then
            tx, ty = follower.pick_target(host, my_r, others, scale)
            follower.target_x = tx
            follower.target_y = ty
            follower.target_host_x = hx
            follower.target_host_y = hy
            follower.target_cell = cell
            follower.target_area = area
            follower.fidget_at = nil
            follower.settled = false
        end
        local path = walking.path(tx, ty, true)
        local stale_start = (px ~= raw_x or py ~= raw_y)
            and path and path[1]
            and math.sqrt((path[1].x - px) ^ 2 + (path[1].y - py) ^ 2) > walking.step * 2
        if stale_start then
            path = { { x = tx, y = ty } }
        end
        local waypoints = path and follower.waypoints(path, px, py) or {}
        if #waypoints == 0 then
            if path then
                -- Already at the snapped grid center for this spot; park here
                -- instead of looping even if the room is tight.
                follower.target_x = px
                follower.target_y = py
                follower.settled = true
                follower.fidget_at = now + math.random(follower.fidget_min_ms, follower.fidget_max_ms)
            else
                follower.clear_target()
                follower.retry_at = now + follower.retry_ms
            end
            return false
        end
        local final = waypoints[#waypoints]
        follower.target_x = final.x
        follower.target_y = final.y
        follower.path = waypoints
        follower.index = 1
        follower.host_x = hx
        follower.host_y = hy
        follower.cell = cell
        follower.area = area
    end
    local step = follower.path[follower.index]
    follower.index = follower.index + 1
    local speed = walking.speed()
    local seg_dx, seg_dy = step.x - px, step.y - py
    local seg_dist = math.sqrt(seg_dx * seg_dx + seg_dy * seg_dy)
    local dur_ms = math.max(100, math.ceil((seg_dist / (speed * follower.fps)) * 1000))
    engine.send("mv", step.x, step.y, speed)
    follower.seen_px = player.x
    follower.seen_py = player.y
    follower.pos_x = step.x
    follower.pos_y = step.y
    follower.seg_from_x = px
    follower.seg_from_y = py
    follower.seg_to_x = step.x
    follower.seg_to_y = step.y
    follower.seg_start_at = now
    follower.seg_dur_ms = dur_ms
    follower.pos_cell = cell
    follower.pos_area = area
    follower.step_at = now
    follower.last_send_at = now
    follower.next_at = now + dur_ms
    return true
end

function bot.follow()
    if following then return false end
    if host_in_cutscene() then
        follower.clear()
        return false
    end
    if party_preparing then
        follower.clear()
        return false
    end
    local role = engine.role()
    if role ~= "follow" and role ~= "quest" then
        follower.clear()
        return false
    end
    if bot.isLeader() then
        follower.clear()
        return false
    end
    if not engine.player.online then
        follower.clear()
        return false
    end
    -- The server refuses a transfer while the account is dead, so the
    -- revival in the wait wrapper has to come first.
    local hp = engine.player.hp
    if hp ~= nil and hp <= 0 then
        follower.clear()
        return false
    end
    -- A reaction may have moved us on purpose: mirroring the host's cell
    -- again would undo it.
    if engine.now() < hold_until then
        follower.clear()
        return false
    end
    local host = host_row()
    if not host or not host.online or not host.area then
        follower.clear()
        return false
    end
    local need_map = not sameMap(engine.player.area, host.area)
    -- The entry cell is where a join and a revival land, so hold briefly
    -- while the host is dead or just spawned there instead of pulling
    -- followers out of a fight the host is about to walk back to. Once the
    -- host enters from a side pad, moves in Enter, or stays past the hold,
    -- follow normally.
    local on_entry = sameMap(host.cell, ENTRY_CELL)
    local arriving = false
    if on_entry then
        local now = engine.now()
        local host_key = tostring(host.area) .. ":" .. tostring(host.pad or "")
        local host_dead = host.hp ~= nil and host.hp <= 0
        local from_spawn = host.pad == nil or sameMap(host.pad, ENTRY_PAD)
        if follower.entry_key ~= host_key then
            follower.entry_key = host_key
            follower.entry_at = now
            follower.entry_x = host.x
            follower.entry_y = host.y
        elseif host_dead then
            follower.entry_at = now
            follower.entry_x = host.x
            follower.entry_y = host.y
        elseif follower.entry_x == nil and host.x ~= nil then
            follower.entry_x = host.x
            follower.entry_y = host.y
        end
        local host_moved = host.x ~= nil and host.y ~= nil
            and follower.entry_x ~= nil and follower.entry_y ~= nil
            and (math.abs(host.x - follower.entry_x) > 8
                or math.abs(host.y - follower.entry_y) > 8)
        arriving = host_dead or (from_spawn and not host_moved
            and (now - follower.entry_at) < follower.entry_hold_ms)
    else
        follower.entry_key = nil
        follower.entry_at = nil
        follower.entry_x = nil
        follower.entry_y = nil
    end
    local need_cell = role == "follow" and host.cell ~= nil and not arriving
        and engine.player.cell ~= host.cell
    local was_walking = (need_map or need_cell)
        and (follower.path ~= nil
            or (follower.next_at ~= nil and engine.now() < follower.next_at)
            or (follower.step_at ~= nil
                and engine.now() - follower.step_at <= follower.settle_ms))
    local stop_x, stop_y
    if was_walking then
        local player = engine.player
        if player.x ~= nil and player.y ~= nil then
            stop_x, stop_y = follower.pos(player.x, player.y, player.cell, player.area, engine.now())
        end
    end
    if role ~= "follow" or arriving or need_map or need_cell then
        follower.clear()
        if need_map or need_cell then follower.reset_pos() end
    end
    if need_map or need_cell then
        local target = tostring(host.area) .. " " .. tostring(host.cell)
        if target ~= follow_target then
            follow_target = target
            follow_notes = {}
        end
        following = true
        local ok, err = pcall(function()
            if was_walking then
                -- Stop at the current position so the walk's updates settle
                -- before a cell change.
                if stop_x ~= nil and stop_y ~= nil then
                    engine.send("mv", stop_x, stop_y, walking.speed())
                end
                if not need_map then
                    engine.wait(follower.settle_ms)
                end
            end
            if need_map then
                -- Join the host's exact instance, private suffix included.
                -- Skip the extra Enter hop when the host's cell and pad are known.
                local target_area = host.area
                local host_map = host.map or target_area:match("^(.-)-%d+$") or target_area
                local join_cell, join_pad
                if role == "follow" and not arriving
                    and type(host.cell) == "string" and host.cell ~= ""
                    and type(host.pad) == "string" and host.pad ~= "" then
                    join_cell, join_pad = host.cell, host.pad
                end
                local function map_changed()
                    local current = host_row()
                    return not current or not current.online or not current.area
                        or not sameMap(current.area, target_area)
                end
                if not join_area(target_area, host_map, follow_note, join_cell, join_pad, map_changed) then
                    return
                end
                wait_map_entered()
                host = host_row()
                if not host or not host.online or not host.area
                    or not sameMap(engine.player.area, host.area) then
                    return
                end
            end
            if role == "follow" and host.cell and engine.player.cell ~= host.cell then
                if sameMap(host.cell, ENTRY_CELL) and arriving then return end
                local target_area, target_cell = host.area, host.cell
                local function target_changed()
                    local current = host_row()
                    return not current or not current.online or not current.area
                        or not sameMap(current.area, target_area)
                        or current.cell ~= target_cell
                end
                -- A locked cell refuses a walk, so a transfer is the fallback.
                enter_cell(target_area, target_cell, host.pad, 1500, follow_note, target_changed)
            end
        end)
        following = false
        if ok then
            last_send_error = nil
        else
            note_send_error("follow", err)
        end
        return ok
    end
    if role == "follow" and not arriving and host.cell ~= nil
        and engine.player.cell == host.cell then
        if engine.player.x == nil or engine.player.y == nil
            or host.x == nil or host.y == nil then
            pcall(engine.resolvePad, host.cell, host.pad or engine.player.pad)
            host = host_row()
            if not host then return false end
        end
        return follower.step(host)
    end
    return false
end

-- The loop every headless account runs: it reads the role on each tick, so
-- a mode change takes effect on the next one without reloading anything.
function bot.partyLoop()
    while true do
        pause_for_cutscene()
        bot.party.tick()
        if not party_preparing then bot.follow() end
        bot.partyAttack()
        engine.wait(50)
    end
end

-- Party phases
--
-- A host script starts one phase in engine.shared. Every required account's
-- VM requires the module path and runs its step(ctx) from bot.partyLoop()
-- until it reports ready or done. Functions cannot cross Lua VMs, so the path
-- is shared and each account does the work against its own inventory and
-- quests. The host waits for every required member, then clears the phase.
bot.party = {}

local PARTY_PHASE = "party:phase"
local PARTY_TIMEOUT = 30000
local PARTY_POLL_MS = 50
local party_attempt = _G.__minerva_party_attempt or 0
local party_phase_id
local party_phase_reported = false

local function party_key(id, member)
    return "party:phase:" .. tostring(id) .. ":" .. tostring(member):lower()
end

local function party_progress_key(id, member)
    return party_key(id, member) .. ":progress"
end

local function phase_error_line(error)
    return tostring(error):match("^[^\n]*") or tostring(error)
end

local function party_rows()
    local rows = {}
    for _, row in ipairs(engine.party()) do
        if row.name then rows[row.name:lower()] = row end
    end
    return rows
end

local function party_member_problem(members)
    local rows = party_rows()
    for _, member in ipairs(members) do
        local name = tostring(member)
        local row = rows[name:lower()]
        if not row then return name .. " is not in the party" end
        if row.status == "offline" then return name .. " is offline" end
    end
end

local function party_module(path)
    local ok, module = pcall(require, path)
    if not ok then return nil, nil, phase_error_line(module) end
    if type(module) == "function" then return module, nil end
    if type(module) == "table" then
        if type(module.step) ~= "function" then
            return nil, nil, "module " .. path .. " has no step function"
        end
        if module.work ~= nil and type(module.work) ~= "function" then
            return nil, nil, "module " .. path .. " work is not a function"
        end
        return module.step, module.work
    end
    return nil, nil, "module " .. path .. " has no step function"
end

local function party_step_result(step, ctx)
    local ok, result = pcall(step, ctx)
    if not ok then return nil, phase_error_line(result) end
    if result == true or result == "ready" then return "ready" end
    if result == "done" then return "done" end
    if result == nil or result == false or result == "working" then return nil end
    return nil, "step returned " .. type(result) .. ", expected ready, done, working, or nil"
end

local function party_result(id, member, status, error)
    local current = engine.shared.get(PARTY_PHASE)
    if type(current) ~= "table" or current.id ~= id then return false end
    local result = { status = status }
    if error then result.error = error end
    engine.shared.set(party_key(id, member), result)
    return true
end

local function party_progress(id, member, value)
    if type(value) ~= "string" and type(value) ~= "number" then return end
    local current = engine.shared.get(PARTY_PHASE)
    if type(current) ~= "table" or current.id ~= id then return end
    engine.shared.set(party_progress_key(id, member), tostring(value))
end

local function party_clear(spec)
    local current = engine.shared.get(PARTY_PHASE)
    if type(current) == "table" and current.id == spec.id then
        engine.shared.clear(PARTY_PHASE)
    end
    for _, member in ipairs(spec.members) do
        engine.shared.clear(party_key(spec.id, member))
        engine.shared.clear(party_progress_key(spec.id, member))
    end
end

local function party_context(spec, member)
    return {
        phase = spec.name,
        id = spec.id,
        args = spec.args,
        account = member,
        report = function(value) party_progress(spec.id, member, value) end,
    }
end

-- The party members a phase includes by default: the host and every online
-- follow or quest account. Solo accounts stay independent.
function bot.party.members()
    local members = {}
    for _, account in ipairs(engine.party()) do
        local role = account.role
        if account.name and (bot.rowIsLeader(account)
            or (account.online and (role == "follow" or role == "quest"))) then
            members[#members + 1] = account.name
        end
    end
    return members
end

-- Joins the host's exact area and cell. A phase with shared work assembles
-- every required member there before the host starts fighting, including
-- quest-role members that normally keep their own cell.
local function party_assemble()
    if host_in_cutscene() then return false end
    local host = host_row()
    if not host or not host.online or not host.area then return false end
    if not sameMap(engine.player.area, host.area) then
        follower.clear()
        follower.reset_pos()
        local target_area = host.area
        local host_map = host.map or target_area:match("^(.-)-%d+$") or target_area
        local join_cell, join_pad
        if type(host.cell) == "string" and host.cell ~= ""
            and type(host.pad) == "string" and host.pad ~= "" then
            join_cell, join_pad = host.cell, host.pad
        end
        local function map_changed()
            local current = host_row()
            return not current or not current.online or not current.area
                or not sameMap(current.area, target_area)
        end
        if not join_area(target_area, host_map, follow_note, join_cell, join_pad, map_changed) then
            return false
        end
        wait_map_entered()
        host = host_row()
        if not host or not host.online or not host.area
            or not sameMap(engine.player.area, host.area) then
            return false
        end
    end
    if host.cell and engine.player.cell ~= host.cell then
        follower.clear()
        follower.reset_pos()
        local target_area, target_cell = host.area, host.cell
        local function target_changed()
            local current = host_row()
            return not current or not current.online or not current.area
                or not sameMap(current.area, target_area)
                or current.cell ~= target_cell
        end
        enter_cell(target_area, target_cell, host.pad, 1500, follow_note, target_changed)
    end
    host = host_row()
    return host ~= nil and sameMap(engine.player.area, host.area)
        and (host.cell == nil or engine.player.cell == host.cell)
end

-- Automatic quest sharing
--
-- A host script using normal quest accept and turn-in calls shares that quest
-- with online quest-role accounts. Members accept and turn in as their own
-- state allows; already completed or unable-to-accept accounts stay helpers.
-- Follow accounts keep their normal role and are not part of the shared quest.

local PARTY_QUEST = "party:quest"
local PARTY_QUEST_POLL_MS = 100
local PARTY_QUEST_TURN_IN_TIMEOUT = 30000
-- How long a barrier still counts a member that has not reported yet
-- as pending: a member behind the host reports within a few ticks,
-- one running a script of its own (or that never started a party
-- loop) never reports and must not hold the host at every turn-in.
local PARTY_QUEST_UNREPORTED_GRACE_MS = 5000
local PARTY_QUEST_EXPIRE_MS = 60000
local party_quest_attempt = 0
local party_quest_host_session
local party_quest_last_touch = 0
local party_quest_states = {}
local party_quest_drop_cache = {}

local party_quest_seen_id
local party_quest_local_final
local party_quest_accept_refused
local party_quest_registered
local party_quest_write_sig

bot.party.quest = { collect_last = 0, collect_at = 0, alignment_last = 0 }

local function party_quest_key(id, member)
    return "party:quest:" .. tostring(id) .. ":" .. tostring(member):lower()
end

-- Caps a spec's parent chain (nested quests) so the shared value stays
-- shallow: ancestors past the fourth are dropped, oldest first.
function bot.party.quest.trim(spec)
    local chain = {}
    local node = spec
    while type(node) == "table" and type(node.parent) == "table" do
        chain[#chain + 1] = node
        node = node.parent
    end
    if #chain > 4 then chain[5].parent = nil end
    return spec
end

local function party_quest_clear(spec)
    local current = engine.shared.get(PARTY_QUEST)
    if type(current) == "table" and current.id == spec.id then
        engine.shared.clear(PARTY_QUEST)
    end
    if party_quest_host_session == spec.id then
        party_quest_host_session = nil
    end
    for _, member in ipairs(spec.members or {}) do
        engine.shared.clear(party_quest_key(spec.id, member))
    end
    party_quest_drop_cache = {}
end

local function party_quest_read()
    local spec = engine.shared.get(PARTY_QUEST)
    if type(spec) ~= "table" or type(spec.id) ~= "string" then return nil end
    if type(spec.touched) == "number"
        and engine.now() - spec.touched > PARTY_QUEST_EXPIRE_MS then
        if not bot.isLeader() then party_quest_clear(spec) end
        return nil
    end
    return spec
end

local function party_shared_members()
    local host = engine.player.name
    if type(host) ~= "string" or host == "" then return nil end
    local members = { host }
    for _, account in ipairs(engine.party()) do
        if not bot.rowIsLeader(account) and account.name and account.online
            and account.role == "quest" then
            members[#members + 1] = account.name
        end
    end
    if #members < 2 then return nil end
    return members
end

local function party_quest_requirements(quest_id)
    local list = {}
    local data = engine.quests()[quest_id]
    if data and data.turnin then
        for _, need in ipairs(data.turnin) do
            list[#list + 1] = { item = need.item, qty = need.qty }
        end
    end
    return list
end

local function party_quest_log(spec)
    local host = tostring(engine.player.name):lower()
    for _, member in ipairs(spec.members or {}) do
        if tostring(member):lower() ~= host then
            local record = engine.shared.get(party_quest_key(spec.id, member))
            local state = type(record) == "table" and record.state or nil
            if state then
                local text = state
                if state == "helper" and record.reason then
                    text = "helper (" .. tostring(record.reason) .. ")"
                elseif state == "error" and record.reason then
                    text = "failed: " .. tostring(record.reason)
                end
                local key = tostring(member):lower()
                if party_quest_states[key] ~= text then
                    party_quest_states[key] = text
                    engine.log("party quest " .. tostring(spec.quest) .. ": "
                        .. tostring(member) .. " " .. text)
                end
            end
        end
    end
end

party_quest_start = function(quest_id)
    if not bot.isLeader() then return end
    if engine.shared.get(PARTY_PHASE) ~= nil then return end
    local members = party_shared_members()
    if not members then return end
    local current = engine.shared.get(PARTY_QUEST)
    local parent
    if type(current) == "table" and current.host == engine.player.name then
        local fresh = type(current.touched) ~= "number"
            or engine.now() - current.touched <= PARTY_QUEST_EXPIRE_MS
        if fresh then
            if current.quest == quest_id and type(current.id) == "string" then
                current.touched = engine.now()
                engine.shared.set(PARTY_QUEST, current)
                party_quest_host_session = current.id
                return
            end
            -- A different quest nests inside the current spec instead of
            -- replacing it: many scripts run whole quest chains as steps of
            -- one quest, and turning the inner quest in resumes the outer.
            parent = current
        end
    end
    party_quest_attempt = party_quest_attempt + 1
    -- The host's alignment (quest slot 41): wrong-side accounts accept
    -- the quest but its drops never land, so members sync to it.
    local alignment = bot.questValue(41)
    local spec = {
        id = tostring(engine.now()) .. "-" .. tostring(party_quest_attempt),
        host = engine.player.name,
        quest = quest_id,
        members = members,
        requirements = party_quest_requirements(quest_id),
        touched = engine.now(),
        alignment = (alignment == 1 or alignment == 2) and alignment or nil,
        parent = parent,
    }
    party_quest_states = {}
    party_quest_drop_cache = {}
    party_quest_last_touch = engine.now()
    engine.shared.set(PARTY_QUEST, bot.party.quest.trim(spec))
    party_quest_host_session = spec.id
    engine.log("party quest " .. tostring(quest_id) .. ": sharing with "
        .. table.concat(members, ", "))
    party_quest_write_sig = nil
    bot.party.quest.fightTarget = nil
    if bot.party.quest.publishHost then bot.party.quest.publishHost(spec) end
end

-- Widens a spec's member list with quest accounts that came online
-- (or switched to quest role) after the host accepted: without this
-- the snapshot at accept time leaves them out of the session for
-- good. Members are only ever added, never dropped: dropping one
-- would orphan its record, and a reconnecting account rejoins its
-- own record instead of starting over mid-quest.
bot.party.quest.joinMembers = function(spec)
    if type(spec) ~= "table" then return end
    if type(spec.members) ~= "table" then
        spec.members = { engine.player.name }
    end
    local joined = party_shared_members()
    if not joined then return end
    local known = {}
    for _, name in ipairs(spec.members) do
        known[tostring(name):lower()] = true
    end
    for _, name in ipairs(joined) do
        if not known[tostring(name):lower()] then
            spec.members[#spec.members + 1] = name
            engine.log("party quest " .. tostring(spec.quest) .. ": "
                .. tostring(name) .. " joined the shared quest")
        end
    end
end

party_quest_touch = function()
    if not bot.isLeader() or party_quest_host_session == nil then return end
    local now = engine.now()
    if now - party_quest_last_touch < 1000 then return end
    local spec = engine.shared.get(PARTY_QUEST)
    if type(spec) ~= "table" or spec.id ~= party_quest_host_session
        or spec.host ~= engine.player.name then
        party_quest_host_session = nil
        return
    end
    if type(spec.touched) == "number"
        and now - spec.touched > PARTY_QUEST_EXPIRE_MS then
        party_quest_host_session = nil
        return
    end
    party_quest_last_touch = now
    bot.party.quest.joinMembers(spec)
    spec.touched = now
    engine.shared.set(PARTY_QUEST, spec)
    if bot.party.quest.publishHost then bot.party.quest.publishHost(spec) end
end

local function party_quest_requirement_for_drop(spec, drop)
    local requirements = type(spec.requirements) == "table" and spec.requirements or {}
    if #requirements == 0 then return nil end
    local function for_id(id)
        for _, need in ipairs(requirements) do
            if need.item == id then return need end
        end
    end
    if type(drop) == "table" then
        drop = drop.item_id or drop.name
        if drop == nil then return nil end
    end
    if type(drop) == "number" then return for_id(drop) end
    local cache_key = spec.id .. ":" .. tostring(drop):lower()
    local cached = party_quest_drop_cache[cache_key]
    if cached then return cached end
    local wanted = tostring(drop):lower()
    local function remember(need)
        if need then party_quest_drop_cache[cache_key] = need end
        return need
    end
    for _, need in ipairs(requirements) do
        local name = engine.inventory.nameOf(need.item)
        if name and name:lower() == wanted then return remember(need) end
    end
    for _, member in ipairs(spec.members or {}) do
        local record = engine.shared.get(party_quest_key(spec.id, member))
        if type(record) == "table" and type(record.names) == "table" then
            for id, name in pairs(record.names) do
                if tostring(name):lower() == wanted then
                    local need = for_id(tonumber(id))
                    if need then return remember(need) end
                    break
                end
            end
        end
    end
end

-- How long a reporting member may sit below a hunt target with no
-- count increase before the hunt barrier stops holding the host for
-- them. Any pending member's count rising re-arms it, so a slow but
-- moving member (quest drops can be very low-rate) is never timed
-- out, only a stuck one: dead, cutscened, in the wrong cell or on the
-- wrong alignment, all of which look identical to the host anyway.
-- A table field, not a chunk local: this chunk is at the local ceiling.
bot.party.quest.huntBarrierTimeout = 300000

-- Tracks one hunt barrier's pending counts (member name, lowercased,
-- to count) under `key`: answers whether the barrier has timed out,
-- meaning no pending count rose for huntBarrierTimeout and
-- the host should stop being held. The release latches until a count
-- rises again, so a caller polling in a loop sees one transition, not
-- alternating answers. Passing nil counts clears the barrier (nothing
-- pending any more). State rides on bot.party.quest like attackHold.
bot.party.quest.barrierStuck = function(key, counts)
    if counts == nil then
        local barrier = bot.party.quest.huntBarrier
        if type(barrier) == "table" and barrier.key == key then
            bot.party.quest.huntBarrier = nil
        end
        return false
    end
    local barrier = bot.party.quest.huntBarrier
    local now = engine.now()
    if type(barrier) ~= "table" or barrier.key ~= key then
        bot.party.quest.huntBarrier = { key = key, since = now,
            counts = counts, released = false }
        return false
    end
    local progressed = false
    for member, count in pairs(counts) do
        if (barrier.counts[member] or 0) < count then progressed = true end
    end
    barrier.counts = counts
    if progressed then
        barrier.since = now
        barrier.released = false
        return false
    end
    if barrier.released then return true end
    local timeout = bot.party.quest.huntBarrierTimeout
    if now - barrier.since >= timeout then
        barrier.released = true
        engine.log("party hunt barrier: " .. tostring(key)
            .. " made no progress for " .. tostring(timeout / 1000)
            .. "s, not holding the host")
        return true
    end
    return false
end

party_quest_hunt_done = function(drop, target)
    if not bot.isLeader() then return true end
    local spec = party_quest_read()
    if not spec or spec.host ~= engine.player.name then return true end
    local need = party_quest_requirement_for_drop(spec, drop)
    if not need then return true end
    -- A published multi turn-in scales the barrier too: members must
    -- hold the full count the turn-in will consume, not one set.
    local wanted = math.max(tonumber(target) or 0,
        need.qty * (spec.turnin_times or 1))
    local rows = party_rows()
    local host = tostring(engine.player.name):lower()
    local pending = {}
    for _, member in ipairs(spec.members or {}) do
        if tostring(member):lower() ~= host then
            local row = rows[tostring(member):lower()]
            if row and row.online and row.status ~= "offline"
                and (bot.rowIsLeader(row) or row.role == "quest") then
                local record = engine.shared.get(party_quest_key(spec.id, member))
                if type(record) == "table" then
                    if record.state == "working" or record.state == "ready" then
                        local count = 0
                        if type(record.items) == "table" then
                            count = tonumber(record.items[tostring(need.item)]) or 0
                        end
                        if count < wanted then
                            pending[tostring(member):lower()] = count
                        end
                    elseif record.state == "done" or record.state == "helper"
                        or record.state == "error" then
                        -- No more item work is required from this member.
                    else
                        pending[tostring(member):lower()] = 0
                    end
                end
                -- No record: the member is not reporting through the party
                -- loop (its own script is running, or it never started), so
                -- waiting on it would stall the host's hunt indefinitely.
                -- A reporting member still holds the hunt until its count
                -- reaches the target, as above.
            end
        end
    end
    party_quest_log(spec)
    local key = "quest " .. tostring(spec.quest) .. ":" .. tostring(spec.id)
        .. ":" .. tostring(need.item)
    if next(pending) == nil then
        bot.party.quest.barrierStuck(key, nil)
        return true
    end
    -- A pending member whose count has not moved for the barrier
    -- timeout stops holding the host: the hunt answers done for it
    -- (the host's own count still gates the hunt loop itself).
    return bot.party.quest.barrierStuck(key, pending)
end

bot.party.huntDone = function(drop, qty)
    if not party_quest_hunt_done(drop, qty) then return false end
    return bot.party.hunt.done(drop, qty)
end

-- Publishes a collect plan (map, items or sends, pace) into the active
-- party quest spec, so quest accounts collect the same map items
-- alongside the host. Answers whether a spec took the plan.
bot.party.collectStart = function(map, items, sends, pace)
    if not bot.isLeader() then return false end
    local spec = party_quest_read()
    if not spec or spec.host ~= engine.player.name then return false end
    local collects = { map = map, pace = pace or 1000 }
    if items then collects.items = items end
    if sends then collects.sends = sends end
    spec.collects = collects
    spec.touched = engine.now()
    local stored = pcall(engine.shared.set, PARTY_QUEST, bot.party.quest.trim(spec))
    if not stored then return false end
    party_quest_host_session = spec.id
    return true
end

-- Waits until no quest member in the spec still reports working or
-- ready (or has not reported within the unreported grace, which
-- defaults to the whole timeout; callers pass the short grace so a
-- member that never reports cannot hold the barrier throughout).
-- Answers true when every member finished, or false and the pending
-- names on timeout.
bot.party.quest.waitMembers = function(spec, timeout_ms, unreported_ms)
    local deadline = engine.now() + timeout_ms
    local unreported_until = engine.now() + (unreported_ms or timeout_ms)
    local last_waiting
    local host = tostring(engine.player.name):lower()
    while true do
        local rows = party_rows()
        party_quest_log(spec)
        local pending = {}
        for _, member in ipairs(spec.members or {}) do
            if tostring(member):lower() ~= host then
                local row = rows[tostring(member):lower()]
                if row and row.online and row.status ~= "offline"
                    and (bot.rowIsLeader(row) or row.role == "quest") then
                    local record = engine.shared.get(party_quest_key(spec.id, member))
                    local state = type(record) == "table" and record.state or nil
                    if state == nil then
                        if engine.now() < unreported_until then
                            pending[#pending + 1] = tostring(member)
                        end
                    elseif state == "working" or state == "ready" then
                        pending[#pending + 1] = tostring(member)
                    end
                end
            end
        end
        local names = table.concat(pending, ", ")
        if names ~= last_waiting then
            last_waiting = names
            if names ~= "" then
                engine.log("party quest " .. tostring(spec.quest)
                    .. ": waiting for " .. names)
            end
        end
        if #pending == 0 then return true, "" end
        if engine.now() >= deadline then
            engine.log("party quest " .. tostring(spec.quest)
                .. ": timeout waiting for " .. names)
            return false, names
        end
        engine.wait(PARTY_QUEST_POLL_MS)
    end
end

party_quest_turn_in = function(quest_id, choice_id, times)
    if not bot.isLeader() then return nil end
    local spec = party_quest_read()
    if not spec or spec.host ~= engine.player.name or spec.quest ~= quest_id then return nil end
    -- Widen once more at publish time: accounts that came online since
    -- the last touch are waited on by this barrier too.
    bot.party.quest.joinMembers(spec)
    if type(choice_id) == "number" and choice_id > 0 then
        spec.choice = choice_id
    end
    spec.turnin_times = times or 1
    spec.touched = engine.now()
    engine.shared.set(PARTY_QUEST, spec)
    party_quest_host_session = spec.id
    -- A member that never reports (its own script is running, or it
    -- never started a party loop) holds this barrier only for the
    -- grace, not the whole timeout: the host's turn-in must not wait
    -- on a ghost at every round of a repeatable farm. Members that
    -- do report working or ready are still waited on in full.
    bot.party.quest.waitMembers(spec, PARTY_QUEST_TURN_IN_TIMEOUT,
        PARTY_QUEST_UNREPORTED_GRACE_MS)
    return spec.id
end

party_quest_turn_in_done = function(session_id, ok)
    local spec = engine.shared.get(PARTY_QUEST)
    if type(spec) == "table" and spec.id == session_id
        and spec.host == engine.player.name then
        local parent = spec.parent
        party_quest_clear(spec)
        party_quest_states = {}
        if ok then
            engine.log("party quest " .. tostring(spec.quest) .. ": complete")
        end
        if type(parent) == "table" and parent.host == engine.player.name then
            parent.touched = engine.now()
            engine.shared.set(PARTY_QUEST, bot.party.quest.trim(parent))
            party_quest_host_session = parent.id
            party_quest_last_touch = engine.now()
        end
    end
end

-- Opens a shared quest the host has already completed so quest accounts
-- behind it can run it with the host as their helper: the host publishes
-- itself as helper (selfState already answers that for a completed
-- non-repeatable quest), publishes the reward choice and turn-in count
-- members wait for, and its hunt/collect steps keep the fight theirs
-- (finished accounts hold casts under attackBlocked). Answers the
-- session id, or nil when this host needs no helper session: not the
-- leader, an explicit party phase is running, no online quest members,
-- the quest data has not loaded, or the completed quest is repeatable
-- (a repeatable quest accepts again instead of helping). `choice` is
-- any reward preference turnIn accepts; with none given the first
-- offered choice is published, the way Shared.turnIn defaults.
bot.party.quest.helperSession = function(quest_id, choice, times)
    if not bot.isLeader() then return nil end
    if engine.shared.get(PARTY_PHASE) ~= nil then return nil end
    if not party_shared_members() then return nil end
    local q = bot.quest(quest_id)
    local data = q.data()
    if not data then return nil end
    local repeatable = not data.once and data.field == nil
    -- Slot-aware completion, not the raw status: a slotted once quest
    -- finished in an earlier session reads "known" after login, with
    -- only its chain slot at the quest's value.
    if repeatable or not q.isCompleted() then return nil end
    party_quest_start(quest_id)
    local spec = party_quest_read()
    if not spec or spec.host ~= engine.player.name or spec.quest ~= quest_id then
        return nil
    end
    bot.party.quest.joinMembers(spec)
    local choice_id = q.rewardChoice(choice)
    if type(choice_id) == "number" and choice_id > 0 then
        spec.choice = choice_id
    end
    spec.turnin_times = times or 1
    spec.touched = engine.now()
    engine.shared.set(PARTY_QUEST, spec)
    party_quest_host_session = spec.id
    bot.party.quest.publishHost(spec)
    engine.log("party quest " .. tostring(quest_id)
        .. ": host already completed, helping members")
    return spec.id
end

-- True when every quest member in the active shared quest already
-- holds `qty` of `drop`, or needs nothing more from the quest (done,
-- helper or error). Unlike huntDone, a member that has not reported
-- yet counts as not holding: the host is ahead, so its own bag says
-- nothing about theirs. With no shared quest there is nothing to wait
-- for, the way huntDone answers.
function bot.party.quest.membersHave(drop, qty)
    if not bot.isLeader() then return true end
    local spec = party_quest_read()
    if not spec or spec.host ~= engine.player.name then return true end
    local need = party_quest_requirement_for_drop(spec, drop)
    if not need then return bot.party.hunt.done(drop, qty) end
    local wanted = math.max(tonumber(qty) or 0,
        (need.qty or 0) * (spec.turnin_times or 1))
    local rows = party_rows()
    local host = tostring(engine.player.name):lower()
    for _, member in ipairs(spec.members or {}) do
        if tostring(member):lower() ~= host then
            local row = rows[tostring(member):lower()]
            if row and row.online and row.status ~= "offline"
                and (bot.rowIsLeader(row) or row.role == "quest") then
                local record = engine.shared.get(party_quest_key(spec.id, member))
                if type(record) ~= "table" then return false end
                if record.state == "done" or record.state == "helper"
                    or record.state == "error" then
                    -- No more item work is required from this member.
                elseif record.state == "working" or record.state == "ready" then
                    local count = 0
                    if type(record.items) == "table" then
                        count = tonumber(record.items[tostring(need.item)]) or 0
                    end
                    if count < wanted then return false end
                else
                    return false
                end
            end
        end
    end
    party_quest_log(spec)
    return true
end

-- Ends a helper session (see helperSession): waits for members still
-- reporting working or ready to finish -- they turn in on the choice
-- and count the session published -- then clears the session and
-- restores any nested parent. Answers true, or false and why when a
-- reporting member is still stuck at the timeout.
bot.party.quest.finishHelper = function(session_id)
    local spec = engine.shared.get(PARTY_QUEST)
    if type(spec) ~= "table" or spec.id ~= session_id
        or spec.host ~= engine.player.name then
        return false, "party quest session is gone"
    end
    local done, names = bot.party.quest.waitMembers(spec,
        PARTY_QUEST_TURN_IN_TIMEOUT, PARTY_QUEST_UNREPORTED_GRACE_MS)
    party_quest_turn_in_done(session_id, done)
    if done then return true end
    return false, "waiting for " .. names
end

-- Clears a helper session without waiting, for a step that failed on
-- the way: members keep whatever they collected and the host's chain
-- moves on instead of hanging on a session nobody is driving.
bot.party.quest.clearHelper = function(session_id)
    party_quest_turn_in_done(session_id, false)
end

-- Publishes the intended multi turn-in count into the active shared
-- quest at hunt time, so member counts and hunt barriers scale to the
-- full count from the start instead of learning it at turn-in, when
-- the hunt is already over. Answers whether a spec took the count.
bot.party.quest.publishTimes = function(quest_id, times)
    if not bot.isLeader() or not times then return false end
    local spec = party_quest_read()
    if not spec or spec.host ~= engine.player.name or spec.quest ~= quest_id then
        return false
    end
    spec.turnin_times = times
    spec.touched = engine.now()
    engine.shared.set(PARTY_QUEST, spec)
    party_quest_host_session = spec.id
    return true
end

local function party_quest_write(spec, me, state, reason, items, names, signature)
    if party_quest_write_sig == signature then return end
    local current = engine.shared.get(PARTY_QUEST)
    if type(current) ~= "table" or current.id ~= spec.id then return end
    party_quest_write_sig = signature
    local record = { state = state, quest = spec.quest }
    if reason then record.reason = tostring(reason) end
    if items then record.items = items end
    if names then record.names = names end
    engine.shared.set(party_quest_key(spec.id, me), record)
end

-- The host's own state for a shared quest, in the same terms members
-- report: working while its turn-in items are short, ready once they are
-- full, helper when the quest is already finished for good. Answers the
-- state, a reason, its item counts and names, and a dedup signature, or
-- nil when the quest data has not loaded yet.
function bot.party.quest.selfState(spec)
    local q = bot.quest(spec.quest)
    local data = q.data()
    if not data then return nil end
    local items, names, sigparts = {}, {}, {}
    local complete = true
    for _, need in ipairs(data.turnin or {}) do
        local item = engine.inventory.lookup(need.item, "bag")
        local count = item and (item.qty or 0) or 0
        local name = (item and item.name) or engine.inventory.nameOf(need.item)
        local key = tostring(need.item)
        items[key] = count
        if name then names[key] = name end
        sigparts[#sigparts + 1] = key .. ":" .. count .. ":" .. tostring(name or "")
        if count < need.qty * (spec.turnin_times or 1) then complete = false end
    end
    local repeatable = not data.once and data.field == nil
    local status = q.status()
    local state, reason
    -- Slot-aware completion, not the raw status: a slotted once quest
    -- finished in an earlier session reads "known" after login, with
    -- only its chain slot at the quest's value.
    if not repeatable and q.isCompleted() then
        state, reason = "helper", "already completed"
    elseif status ~= "accepted" or not complete then
        state = "working"
    else
        state = "ready"
    end
    return state, reason, items, names,
        state .. "|" .. tostring(reason or "") .. "||" .. table.concat(sigparts, ",")
end

-- Publishes the host's own quest record, so members (and the host's own
-- combat gate) can tell a working host from a finished one.
bot.party.quest.publishHost = function(spec)
    if not bot.isLeader() or type(spec) ~= "table" or spec.host ~= engine.player.name then
        return
    end
    local state, reason, items, names, signature = bot.party.quest.selfState(spec)
    if not state then return end
    party_quest_write(spec, engine.player.name, state, reason, items, names, signature)
    bot.party.quest.publishTarget(spec)
end

-- Amends the host record with the monster the host fight is on, so working
-- members can engage that one on their own instead of picking whatever is
-- nearest by id. Called the moment the fight picks a target: the touch
-- publish rides bot.wait ticks, which fight-loop waits (engine.wait) never
-- hit, so without this the record carries no target for a whole fight.
bot.party.quest.publishTarget = function(spec)
    local intended = bot.party.quest.fightTarget
    if not intended or not bot.isLeader() then return end
    spec = spec or party_quest_read()
    if not spec or spec.host ~= engine.player.name then return end
    local key = party_quest_key(spec.id, engine.player.name)
    local record = engine.shared.get(key)
    if type(record) ~= "table" then return end
    if record.target == intended.id and record.targetName == intended.name then return end
    record.target = intended.id
    record.targetName = intended.name
    engine.shared.set(key, record)
end

-- An account that no longer needs this quest's drops (ready, done or
-- helper, the host included) holds its casts while a member that still
-- needs them has not engaged this monster yet, so the unfinished
-- accounts get their hit in before finished accounts' damage ends the
-- fight and the drop with it. Working accounts cast freely, and once
-- every working member is on the monster everyone joins in. Explicit
-- party phases keep their own contract and are not gated.
--
-- Working members engage on their own (party_target's quest fallback), so
-- the hold normally releases within a tick or two. A hold older than 10
-- seconds expires anyway, so a stuck or lagging member stalls one monster
-- briefly instead of the whole party standing idle forever. The hold
-- state rides on bot.party.quest because this chunk is at the 200-local
-- ceiling.
function bot.party.quest.attackBlocked(monster)
    if not monster or type(monster.id) ~= "number" then return false end
    if engine.shared.get(PARTY_PHASE) ~= nil then return false end
    local spec = party_quest_read()
    if not spec then return false end
    local me = engine.player.name
    if type(me) ~= "string" or me == "" then return false end
    local own
    if bot.isLeader() then
        own = bot.party.quest.selfState(spec)
    else
        local record = engine.shared.get(party_quest_key(spec.id, me))
        own = type(record) == "table" and record.state or nil
    end
    if own == nil or own == "working" then return false end
    local rows = party_rows()
    local me_lower = me:lower()
    local blocked = false
    for _, member in ipairs(spec.members or {}) do
        if tostring(member):lower() ~= me_lower then
            local record = engine.shared.get(party_quest_key(spec.id, member))
            if type(record) == "table" and record.state == "working" then
                local row = rows[tostring(member):lower()]
                if row and row.online and row.status ~= "offline"
                    and row.target ~= monster.id then
                    -- A member in another room or cell cannot engage this
                    -- placement at all right now: holding here would stall
                    -- every monster for the whole travel time and still
                    -- not give it the drop. It joins the next fights once
                    -- assemble brings it into the cell.
                    local here = (row.area == nil or engine.player.area == nil
                        or sameMap(row.area, engine.player.area))
                        and (row.cell == nil or engine.player.cell == nil
                            or row.cell == engine.player.cell)
                    if here then blocked = true end
                end
            end
        end
    end
    if not blocked then
        bot.party.quest.attackHold = {}
        return false
    end
    local hold = bot.party.quest.attackHold
    if type(hold) ~= "table" then
        hold = {}
        bot.party.quest.attackHold = hold
    end
    local key = tostring(spec.id) .. ":" .. tostring(monster.id)
    if hold.key ~= key then
        hold.key = key
        hold.at = engine.now()
        return true
    end
    return engine.now() - hold.at < 10000
end

local function party_quest_alive(spec)
    local current = party_quest_read()
    if current and current.id == spec.id then return current end
    party_preparing, party_help_phase = false, false
end

-- Runs one paced collect step for a published plan: travel to the plan's
-- map when away from it, then send the next missing item's node (or the
-- next send in rotation for a sends plan).
function bot.party.quest.collect(spec)
    local plan = spec.collects
    if type(plan) ~= "table" or type(plan.map) ~= "string" then return end
    local function req_qty(need)
        local want = need.qty or 1
        for _, req in ipairs(spec.requirements or {}) do
            if req.item == need.item then
                want = math.max(want, req.qty or 0)
            elseif type(need.item) == "string" then
                local name = engine.inventory.nameOf(req.item)
                if name and name:lower() == need.item:lower() then
                    want = math.max(want, req.qty or 0)
                end
            end
        end
        return want
    end
    local missing
    for _, need in ipairs(plan.items or {}) do
        if bot.inventory.count(need.item) < req_qty(need) then
            missing = need
            break
        end
    end
    if not missing then return end
    local now = engine.now()
    if now - bot.party.quest.collect_last < (plan.pace or 1000) then return end
    if not engine.player.map or engine.player.map:lower() ~= plan.map:lower() then
        pcall(bot.travel, plan.map)
        bot.party.quest.collect_last = engine.now()
        return
    end
    -- Floor-drop map items (Safiria's Spirit Orb, say) are swept up by the
    -- wait wrapper only when registered, as the host's collect does.
    if type(plan.items) == "table" then
        for _, need in ipairs(plan.items) do
            if need.item then bot.drop.add(need.item) end
        end
    end
    bot.party.quest.collect_last = now
    if type(plan.sends) == "table" and #plan.sends > 0 then
        bot.party.quest.collect_at = (bot.party.quest.collect_at % #plan.sends) + 1
        engine.send("getMapItem", plan.sends[bot.party.quest.collect_at])
    elseif missing.send then
        engine.send("getMapItem", missing.send)
    end
end

-- Accept refusals are retried on this pace for the window below before
-- the member settles as a helper for the session: a transient refusal
-- (server never answered, unlock landing a moment later) must not
-- finalise the account as a helper on the first tick. Table fields,
-- not chunk locals: this chunk is at the local ceiling.
bot.party.quest.acceptRetryMs = 1000
bot.party.quest.acceptRetryWindowMs = 30000

-- A member left behind on the previous quest still holds it accepted. When
-- it is ready, turning it in advances the chain slot the current quest's
-- accept was refused on, so the member can accept and carry on instead of
-- staying a helper (and never attacking again) for the rest of the run.
-- Also the stranded case: the host's barrier timed out or its session
-- ended while this member was still working, and the member finished
-- the items afterwards with no session left to turn in under. The last
-- choice and count the shared quest published for this quest win when
-- the bag covers them; otherwise the first offered choice, one turn-in.
-- Answers whether one went in.
local function party_quest_flush_ready()
    for id, row in pairs(engine.quests() or {}) do
        if row.status == "accepted" then
            local held = bot.quest(id)
            local stored = bot.party.quest.lastTurnIn
            local matched = type(stored) == "table" and stored.quest == id
            local data = held.data()
            local choices = data and data.reward_items and data.reward_items.itemsC
            local has_choice = choices and #choices > 0
            local choice = (matched and has_choice and stored.choice)
                or held.rewardChoice()
            local times = matched and stored.times or nil
            if times and not held.isReady(times) then times = nil end
            if held.isReady(times) then
                local ok = held.turnIn(choice, times)
                if ok then return true end
            end
        end
    end
    return false
end

local function party_quest_member(spec, me)
    if party_quest_seen_id ~= spec.id then
        party_quest_seen_id = spec.id
        party_quest_local_final = nil
        party_quest_accept_refused = nil
        party_quest_registered = false
        party_quest_write_sig = nil
        bot.party.quest.collect_last = 0
        bot.party.quest.collect_at = 0
        bot.party.quest.acceptRefusedAt = nil
        bot.party.quest.acceptRefusedSince = nil
    end
    if engine.role() ~= "quest" then
        party_preparing, party_help_phase = false, false
        if not party_quest_local_final then
            party_quest_local_final = "helper"
            engine.shared.set(party_quest_key(spec.id, me), {
                state = "helper",
                reason = "role is " .. tostring(engine.role()),
                quest = spec.quest,
            })
        end
        return
    end
    party_preparing, party_help_phase = true, true
    if not engine.player.online then return end
    if engine.player.hp ~= nil and engine.player.hp <= 0 then return end
    if not pcall(party_assemble) then return end
    local current = party_quest_alive(spec)
    if not current then return end
    spec = current
    -- Remember the host's published choice and count for this quest:
    -- if the session ends before this member turns in (barrier timeout,
    -- host stopped), the stranded flush turns in the same way the host
    -- intended instead of guessing afterwards.
    if spec.turnin_times ~= nil then
        bot.party.quest.lastTurnIn = { quest = spec.quest,
            choice = spec.choice, times = spec.turnin_times }
    end
    if party_quest_local_final then return end
    local q = bot.quest(spec.quest)
    local data = q.data()
    if not data then
        local known, err = q.ensureKnown()
        if not known then
            party_quest_local_final = "helper"
            party_quest_write(spec, me, "helper",
                "quest data unavailable: " .. tostring(err), nil, nil, "helper|unavailable")
            return
        end
        current = party_quest_alive(spec)
        if not current then return end
        spec = current
        data = q.data()
    end
    if type(spec.alignment) == "number" and bot.questValue(41) ~= spec.alignment then
        local now = engine.now()
        if now - bot.party.quest.alignment_last >= 5000 then
            bot.party.quest.alignment_last = now
            engine.send("updateQuest", 41, spec.alignment)
            local spent = 0
            while bot.questValue(41) ~= spec.alignment and spent < 2000 do
                spent = spent + engine.wait(250)
                local current = party_quest_alive(spec)
                if not current then return end
                spec = current
            end
        end
    end
    local status = q.status()
    local repeatable = data and not data.once and data.field == nil
    -- Slot-aware completion, not the raw status: a slotted once quest
    -- finished in an earlier session reads "known" after login (only
    -- its chain slot sits at the quest's value), so the raw status
    -- sends finished members down the accept path, where the server
    -- refuses with "One Time Quest Only" instead of the clean
    -- already-completed helper below.
    if not repeatable and q.isCompleted() then
        party_quest_local_final = "helper"
        party_quest_write(spec, me, "helper", "already completed", nil, nil, "helper|completed")
        return
    end
    if status ~= "accepted" then
        -- Refusals retry on a pace for a bounded window instead of
        -- finalising on the first failed tick: an unlock landing a
        -- moment later (or a ready previous quest flushing below) then
        -- still joins the session. While the window runs the member
        -- reports as a helper, so the host's barriers never wait on an
        -- account that may never accept; the window gives up at the
        -- same bound the turn-in barrier uses.
        local now = engine.now()
        if not party_quest_accept_refused then
            local ok, err = q.accept()
            if not ok then
                party_quest_accept_refused = tostring(err or "server refused")
                bot.party.quest.acceptRefusedAt = now
                bot.party.quest.acceptRefusedSince = now
            end
        elseif now - (bot.party.quest.acceptRefusedAt or now)
            >= bot.party.quest.acceptRetryMs then
            local ok, err = q.accept()
            bot.party.quest.acceptRefusedAt = now
            if ok then
                party_quest_accept_refused = nil
                bot.party.quest.acceptRefusedAt = nil
                bot.party.quest.acceptRefusedSince = nil
            else
                party_quest_accept_refused = tostring(err or "server refused")
            end
        end
        current = party_quest_alive(spec)
        if not current then return end
        spec = current
        if party_quest_accept_refused then
            if party_quest_flush_ready() then
                party_quest_accept_refused = nil
                bot.party.quest.acceptRefusedAt = nil
                bot.party.quest.acceptRefusedSince = nil
                return
            end
            if now - (bot.party.quest.acceptRefusedSince or now)
                >= bot.party.quest.acceptRetryWindowMs then
                party_quest_local_final = "helper"
                party_quest_write(spec, me, "helper",
                    "cannot accept: " .. party_quest_accept_refused, nil, nil, "helper|accept")
                return
            end
            party_quest_write(spec, me, "helper",
                "cannot accept: " .. party_quest_accept_refused, nil, nil,
                "helper|accept-pending")
            return
        end
    end
    if not data then
        party_quest_local_final = "error"
        party_quest_write(spec, me, "error", "quest data is missing", nil, nil, "error|data")
        return
    end
    if not party_quest_registered then
        local drops = {}
        for _, need in ipairs(data.turnin or {}) do drops[#drops + 1] = need.item end
        if #drops > 0 then bot.drop.add(drops) end
        party_quest_registered = true
    end
    bot.party.quest.collect(spec)
    local items, names, sigparts = {}, {}, {}
    local complete = true
    for _, need in ipairs(data.turnin or {}) do
        local item = engine.inventory.lookup(need.item, "bag")
        local count = item and (item.qty or 0) or 0
        local name = (item and item.name) or engine.inventory.nameOf(need.item)
        local key = tostring(need.item)
        items[key] = count
        if name then names[key] = name end
        sigparts[#sigparts + 1] = key .. ":" .. count .. ":" .. tostring(name or "")
        if count < need.qty * (spec.turnin_times or 1) then complete = false end
    end
    local choices = data.reward_items and data.reward_items.itemsC
    local has_choice = choices and #choices > 0
    if not complete then
        party_quest_write(spec, me, "working", nil, items, names,
            "working||" .. table.concat(sigparts, ","))
        return
    end
    if has_choice and spec.choice == nil then
        party_quest_write(spec, me, "ready", "waiting for reward choice", items, names,
            "ready|waiting||" .. table.concat(sigparts, ","))
        return
    end
    if spec.turnin_times == nil then
        party_quest_write(spec, me, "ready", "waiting for turn-in", items, names,
            "ready|turn-in||" .. table.concat(sigparts, ","))
        return
    end
    local ok, err = q.turnIn(has_choice and spec.choice or nil, spec.turnin_times)
    if not ok then
        party_quest_local_final = "error"
        party_quest_write(spec, me, "error",
            "turn-in failed: " .. tostring(err), items, names,
            "error||" .. table.concat(sigparts, ","))
        return
    end
    party_quest_local_final = "done"
    party_quest_write(spec, me, "done", nil, items, names,
        "done||" .. table.concat(sigparts, ","))
end

local function party_quest_tick()
    local spec = party_quest_read()
    if bot.isLeader() then
        party_preparing, party_help_phase = false, false
        return
    end
    -- No session for this account (always, or not in this spec's
    -- snapshot): a ready quest left behind by an ended session turns
    -- in here instead of stranding accepted-and-ready until some
    -- later accept refusal flushes it.
    local function flush_stranded()
        party_preparing, party_help_phase = false, false
        if engine.role() == "quest" and engine.player.online then
            party_quest_flush_ready()
        end
    end
    if not spec then
        flush_stranded()
        return
    end
    local me = engine.player.name
    if type(me) == "string" and type(spec.members) == "table" then
        for _, member in ipairs(spec.members) do
            if type(member) == "string" and member:lower() == me:lower() then
                party_quest_member(spec, me)
                return
            end
        end
    end
    flush_stranded()
end

-- Automatic party hunts
--
-- A host hunt shares its drop and target count with online quest accounts.
-- While the hunt is open they stand with the host, mirror its target and
-- report their own count; the host keeps hunting until every member has the
-- target.

bot.party.hunt = {}
bot.party.hunt.KEY = "party:hunt"
bot.party.hunt.POLL_MS = 100
bot.party.hunt.EXPIRE_MS = 60000
bot.party.hunt.attempt = 0
bot.party.hunt.last_touch = 0
bot.party.hunt.states = {}
bot.party.hunt.seen_id = nil
bot.party.hunt.write_sig = nil

bot.party.hunt.key = function(id, member)
    return bot.party.hunt.KEY .. ":" .. tostring(id) .. ":" .. tostring(member):lower()
end

bot.party.hunt.clear = function(spec)
    if type(spec) ~= "table" then return end
    local current = engine.shared.get(bot.party.hunt.KEY)
    if type(current) == "table" and current.id == spec.id then
        engine.shared.clear(bot.party.hunt.KEY)
    end
    if bot.party.hunt.host_session == spec.id then
        bot.party.hunt.host_session = nil
    end
    for _, member in ipairs(spec.members or {}) do
        engine.shared.clear(bot.party.hunt.key(spec.id, member))
    end
    bot.party.hunt.states = {}
end

bot.party.hunt.read = function()
    local spec = engine.shared.get(bot.party.hunt.KEY)
    if type(spec) ~= "table" or type(spec.id) ~= "string" then return nil end
    if type(spec.touched) == "number"
        and engine.now() - spec.touched > bot.party.hunt.EXPIRE_MS then
        if not bot.isLeader() then bot.party.hunt.clear(spec) end
        return nil
    end
    return spec
end

bot.party.hunt.key_for = function(drop)
    local item = drop
    if type(item) == "table" then item = item.item_id or item.name end
    if type(item) == "number" then return tostring(item), item end
    if type(item) == "string" then return item:lower(), item end
    return nil, nil
end

bot.party.hunt.log = function(spec)
    local host = tostring(engine.player.name):lower()
    for _, member in ipairs(spec.members or {}) do
        if tostring(member):lower() ~= host then
            local record = engine.shared.get(bot.party.hunt.key(spec.id, member))
            local state = type(record) == "table" and record.state or nil
            if state then
                local text = tostring(state)
                if state == "helper" and record.reason then
                    text = "helper (" .. tostring(record.reason) .. ")"
                elseif state == "error" and record.reason then
                    text = "failed: " .. tostring(record.reason)
                end
                local key = tostring(member):lower()
                if bot.party.hunt.states[key] ~= text then
                    bot.party.hunt.states[key] = text
                    engine.log("party hunt " .. tostring(spec.item) .. ": "
                        .. tostring(member) .. " " .. text)
                end
            end
        end
    end
end

bot.party.hunt.touch = function()
    if not bot.isLeader() or bot.party.hunt.host_session == nil then return end
    local now = engine.now()
    if now - bot.party.hunt.last_touch < 1000 then return end
    local spec = engine.shared.get(bot.party.hunt.KEY)
    if type(spec) ~= "table" or spec.id ~= bot.party.hunt.host_session
        or spec.host ~= engine.player.name then
        bot.party.hunt.host_session = nil
        return
    end
    if type(spec.touched) == "number"
        and now - spec.touched > bot.party.hunt.EXPIRE_MS then
        bot.party.hunt.host_session = nil
        return
    end
    bot.party.hunt.last_touch = now
    spec.touched = now
    engine.shared.set(bot.party.hunt.KEY, spec)
end

bot.party.hunt.start = function(drop, qty)
    if not bot.isLeader() then return nil end
    if engine.shared.get(PARTY_PHASE) ~= nil then return nil end
    qty = tonumber(qty) or 0
    if qty <= 0 then return nil end
    local quest = party_quest_read()
    if quest and party_quest_requirement_for_drop(quest, drop) then return nil end
    local members = party_shared_members()
    if not members then return nil end
    local key, item = bot.party.hunt.key_for(drop)
    if key == nil then return nil end
    local current = engine.shared.get(bot.party.hunt.KEY)
    if type(current) == "table" then bot.party.hunt.clear(current) end
    bot.party.hunt.attempt = bot.party.hunt.attempt + 1
    local now = engine.now()
    local spec = {
        id = tostring(now) .. "-" .. tostring(bot.party.hunt.attempt),
        host = engine.player.name,
        item = item,
        key = key,
        qty = qty,
        members = members,
        touched = now,
        started = now,
    }
    bot.party.hunt.states = {}
    bot.party.hunt.last_touch = now
    bot.party.hunt.host_session = spec.id
    engine.shared.set(bot.party.hunt.KEY, spec)
    engine.log("party hunt " .. tostring(spec.item) .. " x" .. tostring(qty)
        .. ": sharing with " .. table.concat(members, ", "))
    return spec.id
end

bot.party.hunt.finish = function(session_id)
    if not bot.isLeader() or session_id == nil then return end
    local spec = engine.shared.get(bot.party.hunt.KEY)
    if type(spec) == "table" and spec.id == session_id
        and spec.host == engine.player.name then
        bot.party.hunt.clear(spec)
    elseif bot.party.hunt.host_session == session_id then
        bot.party.hunt.host_session = nil
    end
end

-- A fight session with no item: quest accounts assemble and fight the
-- host's target while it is open, for work that pays per kill (class
-- rank-up) rather than per drop. The session uses the hunt table, so
-- the usual touch and expiry apply.
bot.party.fightStart = function()
    if not bot.isLeader() then return nil end
    if engine.shared.get(PARTY_PHASE) ~= nil then return nil end
    local members = party_shared_members()
    if not members then return nil end
    local current = engine.shared.get(bot.party.hunt.KEY)
    if type(current) == "table" then bot.party.hunt.clear(current) end
    bot.party.hunt.attempt = bot.party.hunt.attempt + 1
    local now = engine.now()
    local spec = {
        id = tostring(now) .. "-" .. tostring(bot.party.hunt.attempt),
        host = engine.player.name,
        work = true,
        members = members,
        touched = now,
    }
    bot.party.hunt.states = {}
    bot.party.hunt.last_touch = now
    bot.party.hunt.host_session = spec.id
    engine.shared.set(bot.party.hunt.KEY, spec)
    engine.log("party fight: sharing with " .. table.concat(members, ", "))
    return spec.id
end

bot.party.fightFinish = function(session_id)
    bot.party.hunt.finish(session_id)
end

bot.party.hunt.done = function(drop, qty)
    if not bot.isLeader() then return true end
    local spec = bot.party.hunt.read()
    if not spec or spec.host ~= engine.player.name then return true end
    local key = bot.party.hunt.key_for(drop)
    if key ~= spec.key then return true end
    local wanted = math.max(tonumber(qty) or 0, tonumber(spec.qty) or 0)
    local rows = party_rows()
    local host = tostring(engine.player.name):lower()
    local pending = {}
    for _, member in ipairs(spec.members or {}) do
        if tostring(member):lower() ~= host then
            local row = rows[tostring(member):lower()]
            if row and row.online and row.status ~= "offline"
                and (bot.rowIsLeader(row) or row.role == "quest") then
                local record = engine.shared.get(bot.party.hunt.key(spec.id, member))
                if type(record) == "table" then
                    if record.state == "working" or record.state == "ready" then
                        local count = tonumber(record.count) or 0
                        if count < wanted then
                            pending[tostring(member):lower()] = count
                        end
                    elseif record.state == "done" or record.state == "helper"
                        or record.state == "error" then
                    else
                        pending[tostring(member):lower()] = 0
                    end
                else
                    -- No record yet: the member may just be joining
                    -- (assembling to the host), so it holds the hunt
                    -- for the grace window only. One that never
                    -- reports (its own script is running, or it
                    -- never started a party loop) must not hold
                    -- every hunt for the whole barrier timeout.
                    local started = spec.started or spec.touched
                    if type(started) ~= "number"
                        or engine.now() - started
                            < PARTY_QUEST_UNREPORTED_GRACE_MS then
                        pending[tostring(member):lower()] = 0
                    end
                end
            end
        end
    end
    bot.party.hunt.log(spec)
    local key = "hunt:" .. tostring(spec.id) .. ":" .. tostring(spec.key)
    if next(pending) == nil then
        bot.party.quest.barrierStuck(key, nil)
        return true
    end
    return bot.party.quest.barrierStuck(key, pending)
end

bot.party.hunt.member = function(spec, me)
    if bot.party.hunt.seen_id ~= spec.id then
        bot.party.hunt.seen_id = spec.id
        bot.party.hunt.write_sig = nil
        bot.party.hunt.registered = false
    end
    if engine.role() ~= "quest" then
        party_preparing, party_help_phase = false, false
        if bot.party.hunt.write_sig ~= "helper" then
            local current = engine.shared.get(bot.party.hunt.KEY)
            if type(current) == "table" and current.id == spec.id then
                bot.party.hunt.write_sig = "helper"
                engine.shared.set(bot.party.hunt.key(spec.id, me), {
                    state = "helper",
                    reason = "role is " .. tostring(engine.role()),
                })
            end
        end
        return
    end
    party_preparing, party_help_phase = true, true
    if not engine.player.online then return end
    if engine.player.hp ~= nil and engine.player.hp <= 0 then return end
    if not pcall(party_assemble) then return end
    local current = bot.party.hunt.read()
    if not current or current.id ~= spec.id then return end
    spec = current
    if spec.work then
        if bot.party.hunt.write_sig ~= "working" then
            bot.party.hunt.write_sig = "working"
            engine.shared.set(bot.party.hunt.key(spec.id, me), { state = "working" })
        end
        return
    end
    if not bot.party.hunt.registered then
        bot.drop.add(spec.item)
        bot.party.hunt.registered = true
    end
    local count = bot.inventory.count(spec.item)
    local target = tonumber(spec.qty) or 0
    local state = count >= target and "ready" or "working"
    local sig = tostring(count) .. "|" .. state
    if bot.party.hunt.write_sig == sig then return end
    bot.party.hunt.write_sig = sig
    engine.shared.set(bot.party.hunt.key(spec.id, me), {
        state = state,
        count = count,
        qty = target,
    })
end

bot.party.huntTick = function()
    local spec = bot.party.hunt.read()
    if not spec or bot.isLeader() then return end
    local me = engine.player.name
    if type(me) == "string" and type(spec.members) == "table" then
        for _, member in ipairs(spec.members) do
            if type(member) == "string" and member:lower() == me:lower() then
                bot.party.hunt.member(spec, me)
                return
            end
        end
    end
end

bot.party.huntStart = function(drop, qty)
    return bot.party.hunt.start(drop, qty)
end

bot.party.huntFinish = function(session_id)
    bot.party.hunt.finish(session_id)
end

-- Runs this account's local step for the active phase, if it is required.
-- Only bot.partyLoop calls this; the host runs its own step inside prepare.
function bot.party.tick()
    local spec = engine.shared.get(PARTY_PHASE)
    if type(spec) ~= "table" or type(spec.id) ~= "string" then
        party_phase_id, party_phase_reported = nil, false
        party_quest_tick()
        bot.party.huntTick()
        if party_shop.tick then party_shop.tick() end
        return
    end
    if party_phase_id ~= spec.id then
        party_phase_id, party_phase_reported = spec.id, false
    end
    local me = engine.player.name
    local required = false
    if me and type(spec.members) == "table" then
        for _, member in ipairs(spec.members) do
            if type(member) == "string" and member:lower() == me:lower() then
                required = true
                break
            end
        end
    end
    party_help_phase = required and spec.help == true
    if not required then
        party_preparing = false
        return
    end
    party_preparing = true
    if party_help_phase and engine.player.online then
        if not pcall(party_assemble) then
            party_preparing = false
            return
        end
        local current = engine.shared.get(PARTY_PHASE)
        if type(current) ~= "table" or current.id ~= spec.id then
            party_preparing = false
            return
        end
    end
    if party_phase_reported then
        party_preparing = false
        return
    end
    if not engine.player.online then return end
    local step, _, load_error = party_module(spec.module)
    if not step then
        if party_result(spec.id, me, "error", load_error) then party_phase_reported = true end
        party_preparing = false
        return
    end
    local ctx = party_context(spec, me)
    local status, step_error = party_step_result(step, ctx)
    local current = engine.shared.get(PARTY_PHASE)
    if type(current) ~= "table" or current.id ~= spec.id then
        party_preparing = false
        return
    end
    if not engine.player.online then return end
    if step_error then
        if party_result(spec.id, me, "error", step_error) then party_phase_reported = true end
        party_preparing = false
        return
    end
    if status then
        if party_result(spec.id, me, status) then party_phase_reported = true end
        party_preparing = false
    end
end

-- Host entry point. Runs this account's local step, then waits until every
-- required member reports ready or done. Returns true, or false and a reason;
-- the phase and its result keys are cleared either way.
function bot.party.prepare(name, module_path, opts)
    assert(type(name) == "string" and name ~= "", "party phase needs a name")
    assert(type(module_path) == "string" and module_path ~= "", "party phase needs a module path")
    opts = opts or {}
    local timeout = opts.timeout or PARTY_TIMEOUT
    assert(type(timeout) == "number" and timeout >= 0, "party phase timeout is milliseconds")
    local host_name = engine.player.name
    assert(type(host_name) == "string" and host_name ~= "", "party phase needs the host account")
    local requested = opts.members
    if requested == nil then requested = bot.party.members() end
    assert(type(requested) == "table", "party phase members are a list of account names")
    local members, seen = {}, {}
    local function add_member(member)
        assert(type(member) == "string" and member ~= "", "party phase members are account names")
        local key = member:lower()
        if seen[key] then return end
        seen[key] = true
        members[#members + 1] = member
    end
    for _, member in ipairs(requested) do add_member(member) end
    add_member(host_name)

    local problem = party_member_problem(members)
    if problem then
        engine.log("party phase " .. name .. ": " .. problem)
        return false, problem
    end
    local step, work, load_error = party_module(module_path)
    if not step then
        local reason = "host: " .. tostring(load_error)
        engine.log("party phase " .. name .. ": " .. reason)
        return false, reason
    end
    party_attempt = party_attempt + 1
    _G.__minerva_party_attempt = party_attempt
    local spec = {
        id = tostring(engine.now()) .. "-" .. tostring(party_attempt),
        name = name,
        module = module_path,
        members = members,
        args = opts.args,
        help = work ~= nil,
    }
    local wrote, write_error = pcall(engine.shared.set, PARTY_PHASE, spec)
    if not wrote then
        local reason = "host: " .. phase_error_line(write_error)
        engine.log("party phase " .. name .. ": " .. reason)
        return false, reason
    end
    local deadline = engine.now() + timeout
    local function fail(reason)
        party_clear(spec)
        engine.log("party phase " .. name .. ": " .. reason)
        return false, reason
    end
    local ctx = party_context(spec, host_name)
    local host_status
    local last_pending
    local last_progress = {}
    while true do
        if not host_status then
            local status, step_error = party_step_result(step, ctx)
            if step_error then return fail("host: " .. tostring(step_error)) end
            if status then
                engine.shared.set(party_key(spec.id, host_name), { status = status })
                host_status = status
            end
        end
        local rows = party_rows()
        local pending = {}
        local assembled = true
        local host_now = rows[host_name:lower()]
        if work and (not host_now or not host_now.area or not host_now.cell) then
            assembled = false
        end
        for _, member in ipairs(members) do
            local key = tostring(member):lower()
            local row = rows[key]
            if not row then return fail(tostring(member) .. " left the party") end
            if row.status == "offline" then return fail(tostring(member) .. " went offline") end
            if work and host_now
                and (row.area ~= host_now.area or row.cell ~= host_now.cell) then
                assembled = false
            end
            local result = engine.shared.get(party_key(spec.id, member))
            if type(result) == "table" and result.status == "error" then
                return fail(tostring(member) .. ": " .. tostring(result.error or "failed"))
            end
            if type(result) ~= "table" or (result.status ~= "ready" and result.status ~= "done") then
                pending[#pending + 1] = tostring(member)
            end
            local progress = engine.shared.get(party_progress_key(spec.id, member))
            if type(progress) == "string" and progress ~= last_progress[key] then
                last_progress[key] = progress
                engine.log("party phase " .. name .. ": " .. tostring(member) .. ": " .. progress)
            end
        end
        local pending_names = table.concat(pending, ", ")
        if pending_names ~= last_pending then
            last_pending = pending_names
            if pending_names ~= "" then
                engine.log("party phase " .. name .. ": waiting for " .. pending_names)
            end
        end
        if #pending == 0 then
            party_clear(spec)
            return true
        end
        if engine.now() >= deadline then
            if not host_status then return fail("host: timeout") end
            return fail("timeout waiting for " .. table.concat(pending, ", "))
        end
        if work and assembled then
            local ok, err = pcall(work, ctx)
            if not ok then return fail("host objective: " .. phase_error_line(err)) end
        end
        engine.wait(PARTY_POLL_MS)
    end
end

-- Shops

-- The client locks each command briefly (world.lock): pace requests so the
-- next one is not silently dropped.
local SHOP_COOLDOWN = 3000
local BUY_COOLDOWN = 1000
local SELL_COOLDOWN = 1000
local last_shop_open = -SHOP_COOLDOWN

-- Server names are not perfectly trimmed (shop 2434's first row
-- is "1 - The Magician's Desire " with a trailing space), so
-- matching ignores surrounding and repeated whitespace, the
-- way the native inventory counts do.
local function same_name(a, b)
    if a == nil or b == nil then return false end
    local function norm(text)
        return tostring(text):lower():gsub("^%s+", ""):gsub("%s+$", "")
            :gsub("%s+", " ")
    end
    return norm(a) == norm(b)
end

local function in_locations(map, locations)
    for _, location in ipairs(locations) do
        if same_name(location, map) then return true end
    end
    return false
end

local Shop = {}
Shop.__index = Shop

-- A handle for one shop. The client holds one loaded shop at a time, so
-- every action re-checks that this is the current one.
function bot.shop(id, map)
    return setmetatable({ id = id, map = map }, Shop)
end

function Shop:info()
    local shop = engine.shop
    if shop.id ~= self.id then return nil end
    return shop
end

function Shop:locations()
    local info = self:info()
    if info and #info.locations > 0 then return info.locations end
    if self.map then return { self.map } end
    return nil
end

-- Loading a shop or using it from a map it does not belong to drops the
-- connection, so every action checks the map first, even when the shop was
-- already loaded earlier in the same run.
function Shop:open()
    -- The engine sees loadShop on the relay thread before the game SWF
    -- applies it, so engine.shop can already name a shop whose row the
    -- host buy call cannot find yet in world.shopinfo.
    local function host_shop_loaded()
        if not is_host() then return true end
        local shop_id = host_get("world.shopinfo.ShopID")
        return shop_id ~= nil and tostring(shop_id) == tostring(self.id)
    end
    local locations = self:locations()
    assert(locations, "bot.shop(" .. self.id .. "): pass the map the shop lives in")
    local here = engine.player.map
    if not in_locations(here, locations)
        and not (self.map and same_name(here, self.map)) then
        -- "Menu" is not a map: menu shops list it as their location and
        -- live on the map the caller named (or the first real location).
        local target = self.map
        if not target then
            for _, location in ipairs(locations) do
                if not same_name(location, "Menu") then
                    target = location
                    break
                end
            end
        end
        if target then
            engine.log("shop " .. self.id .. ": travelling to " .. target)
            bot.travel(target)
        end
    end
    -- One send is not enough: the client's own loadShop cooldown (3 s) can
    -- silently drop a request made inside its window, and the server can
    -- answer a request sent right after a transfer with a slow-down
    -- refusal. Resend on the cooldown until the reply lands. A send the
    -- server drops for coming too soon after the previous shop load
    -- answers nothing at all, and resending quickly re-arms that window,
    -- so an unanswered send is followed by a quiet spell (no sends) that
    -- grows until a retry lands or the deadline ends the wait.
    local deadline = engine.now() + 300000
    local sent = false
    local quiet_until = 0
    local quiet_ms = 40000
    while not (self:info() and host_shop_loaded()) do
        local now = engine.now()
        if now >= deadline then break end
        if now >= quiet_until and now - last_shop_open >= SHOP_COOLDOWN then
            last_shop_open = now
            if sent then
                engine.log("shop " .. self.id .. ": load not answered, retrying")
            end
            sent = true
            if is_host() then
                -- Right after a transfer the loader world can be
                -- briefly absent and the bridge call raises instead
                -- of answering; that is retryable, not fatal (and a
                -- resend inside the cooldown is what gets the
                -- connection dropped, so pace it like a send).
                local ok, err = pcall(engine.call, "shop", "",
                    { op = "open", id = self.id })
                if not ok then
                    engine.log("shop " .. self.id .. ": open not ready ("
                        .. tostring(err):match("^[^\n]*") .. "), retrying")
                end
            else
                engine.send("loadShop", self.id)
            end
            quiet_until = engine.now() + quiet_ms
            quiet_ms = math.min(quiet_ms * 2, 160000)
        end
        engine.wait(250)
    end
    assert(self:info(), "shop " .. self.id .. " did not load")
    assert(host_shop_loaded(), "shop " .. self.id
        .. " loaded in the engine but not in the client")
    return true
end

-- Rows can share a name (the same costume on gold and AC); the cheapest wins.
-- A number resolves by item id instead, so buy-by-id callers (the class
-- scripts' CLASS_ITEM buys through Shared.buyAndWait) find their row.
function Shop:row(name)
    local info = self:info()
    if type(name) == "number" then
        for _, row in ipairs(info and info.items or {}) do
            if row.item_id == name then return row, { row } end
        end
        return nil, {}
    end
    local rows = {}
    for _, row in ipairs(info.items) do
        if same_name(row.name, name) then rows[#rows + 1] = row end
    end
    local best
    for _, row in ipairs(rows) do
        if not best or row.cost < best.cost then best = row end
    end
    return best, rows
end

-- The server consumes a merge's requirements from the bag and then the house,
-- so both count. The bank does not. One merge grants the row's stack (`qty`,
-- five for the Spell Ink shop), so buying `qty` items takes that many merges
-- worth of each requirement.
local function missing_turnin(row, qty)
    local stack = row.qty and row.qty > 0 and row.qty or 1
    local merges = math.ceil((qty or 1) / stack)
    local missing = {}
    for _, need in ipairs(row.turnin) do
        local want = need.qty * merges
        local in_bag = engine.inventory.lookup(need.item_id, "bag")
        local in_house = engine.inventory.lookup(need.item_id, "house")
        local have = in_bag or in_house
        local held = (in_bag and in_bag.qty or 0) + (in_house and in_house.qty or 0)
        if held < want then
            local name = (have and have.name) or engine.inventory.nameOf(need.item_id)
                or ("item " .. need.item_id)
            missing[#missing + 1] = (want - held) .. " x " .. name
        end
    end
    if #missing == 0 then return nil end
    return "missing " .. table.concat(missing, ", ")
end

local function buy_problem(self, row, qty, opts)
    opts = opts or {}
    local info = self:info()
    if info.merge then
        local missing = missing_turnin(row, qty)
        if missing then return missing end
    else
        -- AdventureCoins are bought with money, so spending them has to be
        -- asked for rather than falling out of a name match. A row tagged as
        -- an AC item can still cost 0 AC, which spends nothing.
        local costs_coins = row.coins and row.cost > 0
        if costs_coins and not opts.coins then
            return "that row costs AdventureCoins: pass { coins = true } to spend them"
        end
        local wallet = costs_coins and engine.player.coins or engine.player.gold
        if wallet ~= nil and wallet < row.cost * qty then
            return "insufficient funds"
        end
    end
    return nil
end

local function send_buy_row(self, row, rows, qty)
    -- The wire quantity is items rounded up to a whole stack
    -- (row.qty per purchase): the server refuses buys that are
    -- not a stack multiple (Power Tonic stack 14 asked as 10
    -- answers "not enough quantity of turn in item").
    local stack = row.qty and row.qty > 0 and row.qty or 1
    local sendQty = math.ceil(qty / stack) * stack
    if is_host() then
        engine.call("shop", "", { op = "buy", item = row.shop_item_id, qty = sendQty })
    else
        engine.send("buyItem", row.item_id, self.id, row.shop_item_id, sendQty)
    end
    engine.wait(BUY_COOLDOWN)
    if #rows > 1 then
        engine.log("shop " .. self.id .. ": bought " .. row.name .. " (" .. row.item_id .. ")"
            .. " among " .. #rows .. " rows with that name")
    end
    return true, row
end

party_shop.KEY = "party:shop"
party_shop.POLL_MS = 100
party_shop.TIMEOUT = 30000
party_shop.BUY_TIMEOUT = 5000
party_shop.EXPIRE_MS = 60000
party_shop.attempt = 0
party_shop.last_touch = 0
party_shop.states = {}

party_shop.key = function(id, member)
    return party_shop.KEY .. ":" .. tostring(id) .. ":" .. tostring(member):lower()
end

party_shop.clear = function(spec)
    if type(spec) ~= "table" then return end
    local current = engine.shared.get(party_shop.KEY)
    if type(current) == "table" and current.id == spec.id then
        engine.shared.set(party_shop.KEY, nil)
    end
    for _, member in ipairs(spec.members or {}) do
        engine.shared.set(party_shop.key(spec.id, member), nil)
    end
    if party_shop.host_session == spec.id then party_shop.host_session = nil end
    party_shop.states = {}
end

party_shop.read = function()
    local spec = engine.shared.get(party_shop.KEY)
    if type(spec) ~= "table" or type(spec.id) ~= "string" then return nil end
    if type(spec.touched) == "number"
        and engine.now() - spec.touched > party_shop.EXPIRE_MS then
        if not bot.isLeader() then party_shop.clear(spec) end
        return nil
    end
    return spec
end

party_shop.alive = function(spec)
    local current = party_shop.read()
    return type(current) == "table" and current.id == spec.id
end

party_shop.log = function(spec)
    local host = tostring(engine.player.name):lower()
    for _, member in ipairs(spec.members or {}) do
        if tostring(member):lower() ~= host then
            local record = engine.shared.get(party_shop.key(spec.id, member))
            local state = type(record) == "table" and record.state or nil
            if state then
                local text = tostring(state)
                if state == "helper" and record.reason then
                    text = "helper (" .. tostring(record.reason) .. ")"
                elseif state == "error" and record.reason then
                    text = "failed: " .. tostring(record.reason)
                end
                local key = tostring(member):lower()
                if party_shop.states[key] ~= text then
                    party_shop.states[key] = text
                    engine.log("party shop " .. tostring(spec.shop) .. ": "
                        .. tostring(member) .. " " .. text)
                end
            end
        end
    end
end

party_shop.touch = function()
    if not bot.isLeader() or party_shop.host_session == nil then return end
    local now = engine.now()
    if now - party_shop.last_touch < 1000 then return end
    local spec = engine.shared.get(party_shop.KEY)
    if type(spec) ~= "table" or spec.id ~= party_shop.host_session
        or spec.host ~= engine.player.name then
        party_shop.host_session = nil
        return
    end
    spec.touched = now
    engine.shared.set(party_shop.KEY, spec)
    party_shop.last_touch = now
end

party_shop.start = function(shop, row, qty, opts)
    if not bot.isLeader() then return nil end
    if engine.shared.get(PARTY_PHASE) ~= nil then return nil end
    local members = party_shared_members()
    if not members then return nil end
    local current = engine.shared.get(party_shop.KEY)
    if type(current) == "table" then party_shop.clear(current) end
    party_shop.attempt = party_shop.attempt + 1
    local now = engine.now()
    local spec = {
        id = tostring(now) .. "-" .. tostring(party_shop.attempt),
        host = engine.player.name,
        shop = shop.id,
        map = engine.player.map or shop.map,
        shop_item_id = row.shop_item_id,
        item_id = row.item_id,
        item_name = row.name,
        qty = qty,
        coins = opts ~= nil and opts.coins == true,
        members = members,
        touched = now,
    }
    party_shop.states = {}
    party_shop.last_touch = now
    party_shop.host_session = spec.id
    engine.shared.set(party_shop.KEY, spec)
    engine.log("party shop " .. tostring(spec.shop) .. ": sharing "
        .. tostring(row.name) .. " x" .. tostring(qty) .. " with "
        .. table.concat(members, ", "))
    return spec
end

party_shop.write = function(spec, me, state, reason)
    local current = engine.shared.get(party_shop.KEY)
    if type(current) ~= "table" or current.id ~= spec.id then return false end
    local record = { state = state }
    if reason then record.reason = tostring(reason) end
    engine.shared.set(party_shop.key(spec.id, me), record)
    return true
end

party_shop.member = function(spec, me)
    if party_shop.seen_id ~= spec.id then
        party_shop.seen_id = spec.id
        party_shop.local_final = nil
    end
    if engine.role() ~= "quest" then
        party_preparing = false
        if not party_shop.local_final then
            party_shop.local_final = "helper"
            party_shop.write(spec, me, "helper",
                "role is " .. tostring(engine.role()))
        end
        return
    end
    party_preparing = true
    if not engine.player.online then return end
    if party_shop.local_final then
        party_preparing = false
        return
    end
    if engine.player.hp ~= nil and engine.player.hp <= 0 then return end

    local shop = bot.shop(spec.shop, spec.map)
    local opened, err = pcall(shop.open, shop)
    if not opened then
        party_shop.local_final = "error"
        party_preparing = false
        party_shop.write(spec, me, "error", "shop open failed: " .. tostring(err))
        return
    end
    if not party_shop.alive(spec) then
        party_preparing = false
        return
    end
    local info = shop:info()
    local row
    if info then
        for _, candidate in ipairs(info.items or {}) do
            if candidate.shop_item_id == spec.shop_item_id then
                row = candidate
                break
            end
        end
    end
    if not row then
        party_shop.local_final = "error"
        party_preparing = false
        party_shop.write(spec, me, "error",
            info and ("no shop row " .. tostring(spec.shop_item_id))
                or "shop did not load")
        return
    end
    if row.kind == "Class" and bot.inventory.owns(row.item_id) then
        party_shop.local_final = "helper"
        party_preparing = false
        party_shop.write(spec, me, "helper", "already owned")
        return
    end
    local opts = { coins = spec.coins == true }
    local problem = buy_problem(shop, row, spec.qty, opts)
    if problem then
        party_shop.local_final = "helper"
        party_preparing = false
        party_shop.write(spec, me, "helper", problem)
        return
    end
    local function held_item(id)
        return bot.inventory.count(id) + bot.inventory.count(id, "house")
    end
    local before = held_item(row.item_id)
    local ok, buy_err = send_buy_row(shop, row, { row }, spec.qty)
    if not ok then
        party_shop.local_final = "error"
        party_preparing = false
        party_shop.write(spec, me, "error", buy_err or "purchase failed")
        return
    end
    local want = before + spec.qty
    local spent = 0
    while held_item(row.item_id) < want do
        if not party_shop.alive(spec) then
            party_preparing = false
            return
        end
        if spent >= party_shop.BUY_TIMEOUT then
            party_shop.local_final = "error"
            party_preparing = false
            party_shop.write(spec, me, "error", "purchase did not arrive")
            return
        end
        spent = spent + engine.wait(100)
    end
    party_shop.local_final = "done"
    party_shop.write(spec, me, "done")
end

party_shop.tick = function()
    local spec = party_shop.read()
    if not spec or bot.isLeader() then return end
    local me = engine.player.name
    if type(me) == "string" and type(spec.members) == "table" then
        for _, member in ipairs(spec.members) do
            if type(member) == "string" and member:lower() == me:lower() then
                party_shop.member(spec, me)
                return
            end
        end
    end
end

party_shop.wait = function(spec)
    local deadline = engine.now() + party_shop.TIMEOUT
    local last_waiting
    local host = tostring(engine.player.name):lower()
    local timed_out = false
    while true do
        local rows = party_rows()
        party_shop.log(spec)
        local pending = {}
        for _, member in ipairs(spec.members or {}) do
            if tostring(member):lower() ~= host then
                local row = rows[tostring(member):lower()]
                if row and row.online and row.status ~= "offline"
                    and (bot.rowIsLeader(row) or row.role == "quest") then
                    local record = engine.shared.get(party_shop.key(spec.id, member))
                    local state = type(record) == "table" and record.state or nil
                    if state == nil or state == "working" then
                        pending[#pending + 1] = tostring(member)
                    end
                end
            end
        end
        local names = table.concat(pending, ", ")
        if names ~= last_waiting then
            last_waiting = names
            if names ~= "" then
                engine.log("party shop " .. tostring(spec.shop)
                    .. ": waiting for " .. names)
            end
        end
        if #pending == 0 then break end
        if engine.now() >= deadline then
            engine.log("party shop " .. tostring(spec.shop)
                .. ": timeout waiting for " .. names)
            timed_out = true
            break
        end
        engine.wait(party_shop.POLL_MS)
    end
    party_shop.log(spec)
    party_shop.clear(spec)
    if not timed_out then
        engine.log("party shop " .. tostring(spec.shop) .. ": complete")
    end
end

party_shop.buy = function(self, row, rows, qty, opts)
    local problem = buy_problem(self, row, qty, opts)
    if problem then return false, problem end
    local session = party_shop.start(self, row, qty, opts)
    local ok, result = send_buy_row(self, row, rows, qty)
    if session then party_shop.wait(session) end
    return ok, result
end

function Shop:buy(name, qty, opts)
    qty = qty or 1
    self:open()
    local row, rows = self:row(name)
    if not row then return false, "no item: " .. tostring(name) end
    return party_shop.buy(self, row, rows, qty, opts)
end

-- Buys the shop row with this item id, where names alone would pick the
-- cheapest row sharing the name.
function Shop:buyId(item_id, qty, opts)
    qty = qty or 1
    self:open()
    local info = self:info()
    local row
    for _, candidate in ipairs(info.items) do
        if candidate.item_id == item_id then row = candidate break end
    end
    if not row then return false, "no shop item: " .. tostring(item_id) end
    return party_shop.buy(self, row, { row }, qty, opts)
end

-- Buys the shop row with this shop item id, where several rows
-- grant the same item id under one name (the gold and AC
-- BattleMage Armor rows in shop 749): buyId would take the
-- first matching row, this takes the row Skua's shopItemID names.
function Shop:buyShopItemId(shop_item_id, qty, opts)
    qty = qty or 1
    self:open()
    local info = self:info()
    local row
    for _, candidate in ipairs(info.items) do
        if candidate.shop_item_id == shop_item_id then row = candidate break end
    end
    if not row then return false, "no shop row: " .. tostring(shop_item_id) end
    return party_shop.buy(self, row, { row }, qty, opts)
end

function Shop:merge(name, qty)
    return self:buy(name, qty)
end

-- A sale belongs to the shop that is open, so make sure the account is in
-- that shop's map before sending it.
bot.inventory = {}

-- Resolves an id, an item row, or a name (exact first, then substring).
local function item_id(item)
    if type(item) == "number" then return item end
    if type(item) == "table" and item.item_id then return item.item_id end
    if type(item) ~= "string" then return nil end
    local row = engine.inventory.lookup(item, "bag")
    if row then return row.item_id end
    return engine.inventory.find(item)[1]
end

-- The client guards equips by cooldown and by what is already equipped, so
-- host mode asks it to send; headless injects and the reply updates state.
function bot.inventory.equip(item)
    local id = item_id(item)
    assert(id, "no such item: " .. tostring(item))
    if is_host() then
        local ok = engine.call("call", "world.sendEquipItemRequest", { { ItemID = id } })
        if ok == false then
            return false, "equip refused (already equipped or cooldown)"
        end
    else
        engine.send("equipItem", id)
    end
    return true
end

-- slot is an equip slot ("Weapon", "co", ...), or an equipped item's name or id.
function bot.inventory.unequip(slot)
    local equipped = engine.inventory.equipped
    local entry = type(slot) == "string" and equipped[slot] or nil
    if not entry then
        local id = item_id(slot)
        for _, row in pairs(equipped) do
            if row.item_id == id then
                entry = row
                break
            end
        end
    end
    if not entry then return false, "not equipped: " .. tostring(slot) end
    if is_host() then
        engine.call("call", "world.sendUnequipItemRequest", { { ItemID = entry.item_id } })
    else
        engine.send("unequipItem", entry.item_id)
    end
    return true
end

function bot.inventory.sell(name, qty)
    qty = qty or 1
    local item = type(name) == "string" and engine.inventory.lookup(name, "bag") or nil
    if not item then return false, "no item: " .. tostring(name) end
    local item_id = item.item_id
    if qty > item.qty then qty = item.qty end
    local info = engine.shop
    if not info.id then return false, "no shop is open" end
    if #info.locations == 0 then
        return false, "shop " .. info.id .. " has no known map"
    end
    bot.shop(info.id):open()
    if is_host() then
        engine.call("shop", "", { op = "sell", item = item_id, qty = qty })
    else
        if not item.char_item_id then
            return false, "no CharItemID for " .. name
        end
        engine.send("sellItem", item_id, qty, item.char_item_id)
    end
    engine.wait(SELL_COOLDOWN)
    return true
end

-- Bank

-- The client's own gap between bank sends.
local BANK_COOLDOWN = 150
local BANK_LOAD_POLLS = 300
-- False until a load lands, then { name, native }: who the snapshot was
-- loaded for, and whether the engine itself marked it loaded. ensureBank
-- uses both to tell a new login apart from a bank emptied by withdrawals.
local bank_loaded = false

-- Resolves an id, an item row, or a name against one list: exact first, then
-- substring. Returns the id and the row.
local function listed_item(scope, item)
    local row = engine.inventory.lookup(item, scope, true)
    if not row then return nil end
    return row.item_id, row
end

-- The bank is keyed by ItemID and loads from any area. These send in both
-- modes: the server enforces what the client's bank window checks, and the
-- reply is what moves the stack.
function bot.inventory.bankLoad()
    -- Host mode asks the client for its HTTP bank (Game.getBank, the fetch
    -- its bank window uses) and the engine snapshots that answer; headless
    -- accounts have no client, so they ask over the socket as before.
    local seq = engine.inventory.bank_seq or 0
    local was_loaded = engine.inventory.bank_loaded == true
    local asked = false
    if is_host() then
        asked = host_call("getBank")
    else
        -- Headless accounts fetch the same HTTP bank engine-side; the
        -- snapshot lands before the call returns. Engines without
        -- fetchBank skip straight to the socket ask below.
        local called, applied = pcall(engine.fetchBank)
        asked = called and applied == true
    end
    if not asked then
        engine.send("loadBank", "All")
    end
    engine.wait(BANK_COOLDOWN)
    -- The answer lands async and callers read bank counts right after this,
    -- so wait for it instead of trusting the fixed gap. A refresh is only
    -- done when the snapshot sequence moves; on a first load, rows that
    -- already landed count too. Engines without the snapshot fields keep
    -- the old rows-only wait and mark-loaded behavior.
    local polls = 0
    while polls < BANK_LOAD_POLLS do
        if engine.inventory.bank_loaded == nil then
            if next(engine.inventory.bank or {}) ~= nil then break end
        elseif (engine.inventory.bank_seq or 0) ~= seq
            or (not was_loaded and next(engine.inventory.bank or {}) ~= nil) then
            break
        end
        polls = polls + 1
        engine.wait(10)
    end
    if engine.inventory.bank_loaded == nil
        or (engine.inventory.bank_seq or 0) ~= seq
        or (not was_loaded and next(engine.inventory.bank or {}) ~= nil) then
        bank_loaded = {
            name = engine.player.name,
            native = engine.inventory.bank_loaded == true,
        }
        return true
    end
    return false, "bank load timed out"
end

-- The whole stack leaves the bag or the house.
function bot.inventory.bankDeposit(item)
    local id, entry = listed_item("bag", item)
    if not entry then
        id, entry = listed_item("house", item)
    end
    if not entry then return false, "no such item: " .. tostring(item) end
    if not entry.char_item_id then return false, "no CharItemID for " .. tostring(item) end
    engine.send("bankFromInv", id, entry.char_item_id)
    engine.wait(BANK_COOLDOWN)
    return true
end

function bot.inventory.bankWithdraw(item)
    bot.inventory.ensureBank()
    local id, entry = listed_item("bank", item)
    if not entry then return false, "not in the bank: " .. tostring(item) end
    if not entry.char_item_id then return false, "no CharItemID for " .. tostring(item) end
    engine.send("bankToInv", id, entry.char_item_id)
    engine.wait(BANK_COOLDOWN)
    return true
end

-- The carried stack and the bank stack trade places.
function bot.inventory.bankSwap(inv_item, bank_item)
    bot.inventory.ensureBank()
    local inv_id, inv_entry = listed_item("bag", inv_item)
    if not inv_entry then
        inv_id, inv_entry = listed_item("house", inv_item)
    end
    if not inv_entry then return false, "no such item: " .. tostring(inv_item) end
    local bank_id, bank_entry = listed_item("bank", bank_item)
    if not bank_entry then return false, "not in the bank: " .. tostring(bank_item) end
    if not inv_entry.char_item_id or not bank_entry.char_item_id then
        return false, "no CharItemID for the swap"
    end
    engine.send("bankSwapInv", inv_id, inv_entry.char_item_id, bank_id, bank_entry.char_item_id)
    engine.wait(BANK_COOLDOWN)
    return true
end

local function inventory_query(opts)
    local scope, temp_only = "bag", false
    if type(opts) == "string" then
        scope = opts
    elseif type(opts) == "table" then
        scope = opts.scope or "bag"
        temp_only = opts.temp == true
    end
    if scope == "temp" then
        scope, temp_only = "bag", true
    end
    return scope, temp_only
end

-- Bag count by default; "bank", "house", and "equipped" select the other
-- lists. An item id or an exact case-insensitive name both resolve. opts.temp
-- limits a bag count to temporary quest rows.
function bot.inventory.count(item, opts)
    local scope, temp_only = inventory_query(opts)
    return engine.inventory.count(item, scope, temp_only)
end

-- Counts a list of item ids or names in one native pass. The result is keyed
-- by id for numeric/id rows and by the normalized name for name rows.
function bot.inventory.counts(items, opts)
    local scope, temp_only = inventory_query(opts)
    return engine.inventory.counts(items, scope, temp_only)
end

-- Free slots in one pool ("bag", "misc", "class" or "house"), or nil when the
-- engine has not reported its limits. The client caps the bag and misc pools
-- separately at iBagSlots (InvCat.isFullFor) and the house at iHouseSlots.
function bot.inventory.freeSlots(pool)
    pool = pool or "bag"
    if pool == "class" then return nil end
    local used = engine.inventory.used
    if type(used) ~= "table" then return nil end
    local slots = pool == "house" and engine.inventory.house_slots
        or engine.inventory.bag_slots
    if slots == nil then return nil end
    return math.max(0, slots - (used[pool] or 0))
end

-- Whether qty of an item can land: a stack already in the bag with room takes
-- it, otherwise the client's pool for the item needs a free slot. Answers true
-- when an older engine has no capacity data, or false and a reason like
-- "bag inventory is full: 120/120".
function bot.inventory.spaceFor(item, qty)
    qty = qty or 1
    if type(engine.inventory.canReceive) ~= "function" then return true end
    if engine.inventory.canReceive(item, qty) then return true end
    local pool = type(engine.inventory.poolOf) == "function"
        and engine.inventory.poolOf(item) or nil
    pool = pool or "bag"
    local used = engine.inventory.used
    local slots = pool == "house" and engine.inventory.house_slots
        or engine.inventory.bag_slots
    local detail = ""
    if type(used) == "table" and slots ~= nil then
        detail = ": " .. tostring(used[pool] or 0) .. "/" .. tostring(slots)
    end
    return false, tostring(pool) .. " inventory is full" .. detail
end

-- The bank is loaded at most once per script VM, until the engine drops
-- the snapshot (a new login clears it) or a load times out. A snapshot the
-- engine already has, however it arrived, counts as loaded here too.
function bot.inventory.ensureBank()
    if engine.inventory.bank_loaded then
        bank_loaded = { name = engine.player.name, native = true }
        return true
    end
    if bank_loaded then
        local stale = engine.player.name ~= bank_loaded.name
            or (bank_loaded.native and engine.inventory.bank_loaded == false)
        if not stale then return true end
        bank_loaded = false
    end
    return bot.inventory.bankLoad()
end

-- Carried, stored, housed, or equipped all count as owned.
function bot.inventory.owns(item)
    bot.inventory.ensureBank()
    return bot.inventory.count(item) > 0
        or bot.inventory.count(item, "bank") > 0
        or bot.inventory.count(item, "house") > 0
        or bot.inventory.count(item, "equipped") > 0
end

-- Drops

-- Filters registered for this run: ids and lower-case names each.
local drop_filters = {}
-- Hunts register their target on every pass, so remember what is already
-- covered instead of adding a duplicate filter each time.
local drop_ids = {}
local drop_names = {}
-- item id -> last claim time, so a drop is not re-requested while the
-- server is still granting the pickup.
local drop_claims = {}
local DROP_CLAIM_MS = 3000

local function drop_filter(list)
    local filter = { ids = {}, names = {} }
    for _, entry in ipairs(list or {}) do
        if type(entry) == "number" then
            filter.ids[entry] = true
        else
            filter.names[tostring(entry):lower()] = true
        end
    end
    return filter
end

local function filter_match(filter, item)
    return filter.ids[item.item_id] ~= nil
        or filter.names[(item.name or ""):lower()] ~= nil
end

local function claim(item)
    local now = engine.now()
    local last = drop_claims[item.item_id]
    if last and now - last < DROP_CLAIM_MS then return false end
    drop_claims[item.item_id] = now
    if is_host() then
        -- The drop clip's own send (DFrame2MC.yClick), so the client keeps
        -- its floor and bag in sync with the reply.
        local ok_room, room = pcall(engine.call, "get", "world.curRoom")
        if ok_room and room ~= nil then
            pcall(
                engine.call,
                "call",
                "world.rootClass.sfc.sendXtMessage",
                { "zm", "getDrop", { item.item_id }, "str", room }
            )
        end
    else
        engine.send("getDrop", item.item_id)
    end
    return true
end

local function reject(item)
    if is_host() then
        -- The panel's own decline, so its list and the classic frames forget
        -- the item the way a click on the decline button does.
        pcall(engine.call, "rejectDrop", "", { item = item.item_id })
    end
    -- Both modes forget it engine-side, so no later sweep claims it.
    engine.rejectDrop(item.item_id)
end

local function sweep(want)
    local claimed = 0
    for _, item in ipairs(engine.drops()) do
        if want(item) and claim(item) then claimed = claimed + 1 end
    end
    return claimed
end

local function drop_match(item)
    -- O(1) aggregate sets, not a scan of every filter ever registered: the
    -- wait wrapper sweeps on every tick inside one instruction-budget
    -- slice, and filters × floor drops grows past the budget on long runs.
    return drop_ids[item.item_id] ~= nil
        or drop_names[(item.name or ""):lower()] ~= nil
end

local function register_drop(list)
    local filter = drop_filter(list)
    local added = false
    for id in pairs(filter.ids) do
        if drop_ids[id] then
            filter.ids[id] = nil
        else
            drop_ids[id] = true
            added = true
        end
    end
    for name in pairs(filter.names) do
        if drop_names[name] then
            filter.names[name] = nil
        else
            drop_names[name] = true
            added = true
        end
    end
    if added then drop_filters[#drop_filters + 1] = filter end
end

bot.drop = {}

-- Registers items to pick up automatically while the script runs. Entries
-- are item ids (numbers) or item names (strings).
function bot.drop.register(list)
    register_drop(list)
end

-- Adds one item (or a list) to the registered drops, alongside anything
-- already registered.
function bot.drop.add(item)
    bot.drop.register(type(item) == "table" and item or { item })
end

bot.registerDrop = bot.drop.register

-- Forgets every registered filter.
function bot.drop.clear()
    drop_filters = {}
    drop_ids = {}
    drop_names = {}
end

-- Claims the listed items now, or everything on the floor when the list is
-- empty. Returns how many claims were sent.
function bot.drop.pickup(list)
    list = list or {}
    local filter = drop_filter(list)
    local all = #list == 0
    return sweep(function(item)
        return all or filter_match(filter, item)
    end)
end

-- Registered drops are serviced on every wait tick, so a bot that is
-- killing, walking or waiting still picks them up. The filters live in this
-- Lua state, so they end with the run. The unwrapped wait is kept across
-- reloads so a new helper replaces the wrapper instead of stacking on the
-- previous run's filters.
local raw_wait = _G.__minerva_raw_wait
if raw_wait == nil then
    raw_wait = engine.wait
    _G.__minerva_raw_wait = raw_wait
end

local CUTSCENE_POLL_MS = 100
local cutscene_paused = false

pause_for_cutscene = function()
    while host_in_cutscene() do
        if not cutscene_paused then
            cutscene_paused = true
            engine.log("cutscene: paused")
        end
        raw_wait(CUTSCENE_POLL_MS)
    end
    if cutscene_paused then
        cutscene_paused = false
        engine.log("cutscene: resumed")
    end
end

-- Monster drop tables
--
-- getMonsterDrops answers per monster, and the table belongs to the monster
-- type, so one request per MonID covers a whole map. engine.monsterDrops() is
-- keyed by MonID: a type that is absent was never answered, which is not the
-- same as a type that drops nothing, and a lookup reports the difference
-- instead of answering from tables it never fetched.

local DROP_SCAN = { pace = 800, timeout = 5000 }

bot.monsterDrops = {}

-- A table belongs to the monster type and never changes, but the engine's copy
-- ends with the room. The catalog keeps what the map answered, keyed by map
-- name, so leaving and coming back does not repeat the whole walk. A private
-- room keeps its number for the run, so the same room does come back. It is
-- handed over through the VM's own global because this file is re-run before
-- every script, and a reload should not forget a map it already asked about.
local catalog = _G.__minerva_drop_catalog
if catalog == nil then
    catalog = {}
    _G.__minerva_drop_catalog = catalog
end

local function catalog_room(map)
    map = map or engine.player.map
    if not map then return nil end
    local room = catalog[map]
    if not room then
        room = {}
        catalog[map] = room
    end
    return room
end

-- The live tables with the catalog behind them: what this room answered, and
-- what the same map answered earlier in the run.
local function drop_tables()
    local live = engine.monsterDrops()
    local room = catalog[engine.player.map]
    if not room then return live end
    local merged = {}
    for mon_id, list in pairs(room) do merged[mon_id] = list end
    for mon_id, list in pairs(live) do merged[mon_id] = list end
    return merged
end

local function remember_drops(mon_id)
    local list = engine.monsterDrops()[mon_id]
    if list == nil then return end
    local room = catalog_room()
    if room then room[mon_id] = list end
end

-- The room's cells that hold a monster, in placement order: the cells a scan
-- has to stand in, and the order a hunt searches them.
local function monster_cells()
    local rows = {}
    for mon_map_id, row in pairs(engine.placements()) do
        if row.cell then rows[#rows + 1] = { id = mon_map_id, cell = row.cell } end
    end
    table.sort(rows, function(a, b) return a.id < b.id end)
    local cells, seen = {}, {}
    for _, row in ipairs(rows) do
        if not seen[row.cell] then
            seen[row.cell] = true
            cells[#cells + 1] = row.cell
        end
    end
    return cells
end

-- One MonMapID per monster type, lowest first, so a scan asks once per type.
-- A cell limits the scan to types placed there: the server only fills a
-- table for monsters in the player's own cell and answers empty for the
-- rest, so asking room-wide from one cell mostly collects empty replies.
local function scan_targets(cell)
    local placements = {}
    for mon_map_id, row in pairs(engine.placements()) do
        if row.mon_id and (cell == nil or row.cell == cell) then
            placements[#placements + 1] = { mon_map_id = mon_map_id, mon_id = row.mon_id }
        end
    end
    table.sort(placements, function(a, b) return a.mon_map_id < b.mon_map_id end)
    local seen, targets = {}, {}
    for _, entry in ipairs(placements) do
        if not seen[entry.mon_id] then
            seen[entry.mon_id] = true
            targets[#targets + 1] = entry
        end
    end
    return targets
end

-- Asks for every type's table in one cell and waits for each answer. The
-- server only answers for monsters in the player's own cell, so a cell is the
-- unit of a scan. Types the catalog already holds are not asked again.
-- Answers { total, answered, unknown, aborted, complete, cell }: `unknown`
-- lists the types that never answered, so an incomplete scan is visible rather
-- than looking like a room where nothing drops.
local function scan_cell(cell, opts)
    local pace = opts.pace or DROP_SCAN.pace
    local timeout = opts.timeout or DROP_SCAN.timeout
    local area = engine.player.area
    local tables = drop_tables()
    local targets = scan_targets(cell)
    local result = { total = #targets, answered = 0, unknown = {}, aborted = false, cell = cell }
    local unanswered = 0
    for _, target in ipairs(targets) do
        if tables[target.mon_id] == nil then
            unanswered = unanswered + 1
        else
            result.answered = result.answered + 1
            remember_drops(target.mon_id)
        end
    end
    if unanswered > 0 then
        engine.log("scan drops: asking server for", unanswered,
            "type(s) in cell", cell or "(room)")
    end
    local sent = 0
    for _, target in ipairs(targets) do
        if tables[target.mon_id] == nil then
            if sent > 0 then engine.wait(pace) end
            if cell ~= nil and bot.cell() ~= cell then
                result.aborted = true
                break
            end
            sent = sent + 1
            engine.requestMonsterDrops(target.mon_map_id)
            local spent, got = 0, false
            while spent < timeout do
                -- The tables are cleared with the room, so a reply for the
                -- room we just left must not be read as this one's.
                if engine.player.area ~= area
                    or (cell ~= nil and bot.cell() ~= cell) then
                    result.aborted = true
                    break
                end
                if engine.monsterDrops()[target.mon_id] ~= nil then
                    got = true
                    break
                end
                spent = spent + engine.wait(100)
            end
            if result.aborted then break end
            if got then
                result.answered = result.answered + 1
                remember_drops(target.mon_id)
            else
                result.unknown[#result.unknown + 1] = target.mon_id
            end
        end
    end
    result.complete = not result.aborted and #result.unknown == 0
    if sent > 0 then
        engine.log("scan drops done: answered", result.answered,
            "unknown", #result.unknown, "aborted", result.aborted)
    end
    return result
end

-- A scan of the whole room: every cell that holds a monster needs the player
-- standing in it, so the walk visits each one, asks its types, and returns to
-- the cell it started from when asked to. Answers the same summary with
-- `cells` per cell and `skipped` for cells the walk could not enter.
local function walk_scan(opts)
    local start = bot.cell()
    local map = engine.player.map
    local area = engine.player.area
    local result = {
        total = 0,
        answered = 0,
        unknown = {},
        skipped = {},
        aborted = false,
        cells = {},
        cell = start,
    }
    local function add(cell, one)
        result.cells[cell or "?"] = one
        result.total = result.total + one.total
        result.answered = result.answered + one.answered
        for _, mon_id in ipairs(one.unknown) do
            result.unknown[#result.unknown + 1] = mon_id
        end
        if one.aborted then result.aborted = true end
    end
    add(start, scan_cell(start, opts))
    for _, cell in ipairs(monster_cells()) do
        if result.aborted or engine.player.area ~= area then
            result.aborted = true
            break
        end
        if cell ~= bot.cell() then
            local entered = map ~= nil and bot.travel(map, cell) ~= false
            if entered then
                add(cell, scan_cell(cell, opts))
            else
                result.skipped[#result.skipped + 1] = cell
            end
        end
    end
    result.complete = not result.aborted and #result.unknown == 0 and #result.skipped == 0
    if opts.return_to and not result.aborted and engine.player.area == area then
        local back = type(opts.return_to) == "string" and opts.return_to or start
        if back and bot.cell() ~= back and map ~= nil then
            bot.travel(map, back)
        end
    end
    engine.log("scan drops room: cells", #result.cells, "answered", result.answered,
        "unknown", #result.unknown, "skipped", #result.skipped)
    return result
end

-- One cell by default, the whole room with { walk = true }. { all = true } is
-- the old name for the room walk: asking room-wide from one cell only ever
-- collected empty replies, because the server answers per cell.
function bot.monsterDrops.scan(opts)
    opts = opts or {}
    if opts.walk or opts.all then return walk_scan(opts) end
    return scan_cell(opts.cell or bot.cell(), opts)
end

local function drop_matches(drop, query)
    if type(query) == "number" then return drop.item_id == query end
    return (drop.name or ""):lower() == tostring(query):lower()
end

-- A gated drop never lands without its quest, so walking to that monster for
-- it wastes the trip. sReqQuests names the quest ids; questGated names them,
-- for an item the server sent without ids. An item shared by several quests
-- lists all of them and drops for any one of those quests, so the ids are
-- an any-of too: requiring every one would hide a drop the account can get.
local function drop_obtainable(drop, quests)
    if #drop.req_quests > 0 then
        for _, id in ipairs(drop.req_quests) do
            local quest = quests[id]
            if quest and (quest.status == "accepted" or quest.status == "completed") then
                return true
            end
        end
        return false
    end
    if #drop.quest_gated > 0 then
        for _, name in ipairs(drop.quest_gated) do
            local wanted = name:lower()
            for _, quest in pairs(quests) do
                if (quest.name or ""):lower() == wanted
                    and (quest.status == "accepted" or quest.status == "completed") then
                    return true
                end
            end
        end
        return false
    end
    return true
end

-- Every type in the room has an answered table, so a hit list cannot be
-- missing a monster that does drop the item.
local function tables_complete(placements, tables)
    for _, row in pairs(placements) do
        if row.mon_id and tables[row.mon_id] == nil then return false end
    end
    return true
end

-- Where an item drops. Answers the best cell and the monsters in it that drop
-- the item, with every other cell ranked behind it: the cell you stand in
-- first, then the most monsters that drop it, then the least to clear. Each
-- monster is { mon_map_id, mon_id, name }, so bot.kill takes one by name or by
-- MonMapID. `complete` is false when some type in the room was never answered,
-- so a caller can tell a miss from an unfinished scan. Pass { gated = true }
-- to include drops whose quest the account does not have.
function bot.monsterDrops.where(item, opts)
    opts = opts or {}
    local quests = engine.quests()
    local tables = drop_tables()
    local placements = engine.placements()
    local here = engine.player.cell

    local types = {}
    for mon_id, list in pairs(tables) do
        for _, drop in ipairs(list) do
            if drop_matches(drop, item) and (opts.gated or drop_obtainable(drop, quests)) then
                types[mon_id] = true
                break
            end
        end
    end

    local by_cell, per_cell = {}, {}
    for mon_map_id, row in pairs(placements) do
        local cell = row.cell or "?"
        per_cell[cell] = (per_cell[cell] or 0) + 1
        if types[row.mon_id] then
            local entry = by_cell[cell]
            if not entry then
                entry = { cell = cell, monsters = {} }
                by_cell[cell] = entry
            end
            entry.monsters[#entry.monsters + 1] = {
                mon_map_id = mon_map_id,
                mon_id = row.mon_id,
                name = row.name,
            }
        end
    end

    local cells = {}
    for cell, entry in pairs(by_cell) do
        table.sort(entry.monsters, function(a, b) return a.mon_map_id < b.mon_map_id end)
        entry.in_cell = per_cell[cell] or #entry.monsters
        cells[#cells + 1] = entry
    end
    table.sort(cells, function(a, b)
        if (a.cell == here) ~= (b.cell == here) then return a.cell == here end
        if #a.monsters ~= #b.monsters then return #a.monsters > #b.monsters end
        if a.in_cell ~= b.in_cell then return a.in_cell < b.in_cell end
        return a.cell < b.cell
    end)

    local best = cells[1]
    return {
        cell = best and best.cell,
        monsters = best and best.monsters or {},
        in_cell = best and best.in_cell or 0,
        complete = tables_complete(placements, tables),
        cells = cells,
    }
end

-- Hunting

local HUNT_TIMEOUT = 600000
-- A failed travel is retried this many passes before its cell counts as
-- unreachable. One failure proves nothing about the cell: a backgrounded
-- host client fails every travel while its SWF is frozen, and marking the
-- cell unreachable on the first failure ends hunts that a retry would
-- have carried through once the client comes back.
local TRAVEL_FAIL_LIMIT = 3

-- Bag count of one drop, by item id or exact name. Temporary quest items are
-- bag rows too, so one count covers temp and counted drops; opts.temp counts
-- only temporary rows, for quest items whose name is also a permanent item.
local function hunt_count(drop, temp)
    if temp then return bot.inventory.count(drop, { temp = true }) end
    return bot.inventory.count(drop)
end

-- Kills monsters until the bag holds qty of a drop ({ absolute = false }
-- instead rises by qty from the count at call time). Drop tables only fill
-- for monsters in the
-- player's own cell, so the hunt searches cell by cell: scan this cell, ask
-- monsterDrops.where() among the tables collected so far, and move to the
-- next unscanned cell when the dropper is not found yet. Drop rate only
-- changes the kill count, never the outcome; respawns, cleared cells and a
-- death's walk back are picked up on the next pass. opts: monster (pin one),
-- map (join it first), timeout (overall ms, false for none), quest (the
-- quest object feeding the hunt; the hunt stops if it is no longer
-- accepted; stop_when, when given, is checked each pass and stops the
-- hunt early with true, "ready" when it answers true, so a caller can
-- act on whatever changed (a side quest coming ready, say) and resume
-- the hunt after; it never overrides the party barrier: a host that
-- holds the target while members are still short keeps hunting until
-- they hold it too). A room that vanishes mid-hunt (its placements empty
-- out) is rejoined a few times before the hunt gives up. Answers true, or
-- false and a reason: an incomplete scan in a cell, nothing obtainable
-- dropping it anywhere in the room (the quest may not be accepted), a pinned
-- monster that does not drop it, or a timeout.
function bot.hunt(drop, qty, opts)
    opts = opts or {}
    qty = qty or 1
    -- A leader holding a helper session for the quest this drop
    -- feeds hunts for the members' counts, not its own bag: the
    -- quest is completed for the host, so its drops never land for
    -- it, and only the members' counts can end the hunt. This is
    -- the same gating completeQuest asks for with opts.helper,
    -- detected here so plain script hunts help their members too.
    if not opts.helper and bot.isLeader() then
        local quest_spec = party_quest_read()
        if quest_spec and quest_spec.host == engine.player.name
            and party_quest_requirement_for_drop(quest_spec, drop) then
            local state = bot.party.quest.selfState(quest_spec)
            if state == "helper" then opts.helper = true end
        end
    end
    -- Registering the target keeps auto-reject from discarding it mid-hunt,
    -- and lets the wait sweep claim it as soon as it lands.
    bot.drop.add(drop)
    local timeout = opts.timeout
    if timeout == nil then timeout = HUNT_TIMEOUT end
    -- A helper hunt ends on the members' counts, not the host's bag,
    -- which may never move: an unbounded hunt needs the default bound.
    if opts.helper and timeout == false then timeout = HUNT_TIMEOUT end
    local absolute = opts.absolute ~= false
    local target = absolute and qty or hunt_count(drop, opts.temp) + qty
    local hunt = bot.party.huntStart(drop, target)
    local function finish(ok, why)
        bot.party.huntFinish(hunt)
        return ok, why
    end
    local started = engine.now()
    -- Already satisfied: no travel, no scan. A helper hunt is satisfied
    -- by the members' counts alone (see bot.party.quest.membersHave).
    if opts.helper then
        if bot.party.quest.membersHave(drop, target) then return finish(true) end
    elseif absolute and hunt_count(drop, opts.temp) >= qty
        and bot.party.huntDone(drop, target) then return finish(true) end
    if opts.map and not sameMap(engine.player.map, opts.map) then
        bot.travel(opts.map)
    end
    -- A pinned monster's cell is known from placements, so start there
    -- instead of searching cell by cell from wherever the player stands.
    local map = opts.map or engine.player.map
    if opts.monster and map then
        local wanted = tostring(opts.monster):lower()
        local rows = {}
        for id, row in pairs(engine.placements()) do
            if row.cell and row.name and row.name:lower() == wanted then
                rows[#rows + 1] = { id = id, cell = row.cell }
            end
        end
        table.sort(rows, function(a, b) return a.id < b.id end)
        if rows[1] and bot.cell() ~= rows[1].cell then
            engine.log("hunt", tostring(opts.monster), "in cell", rows[1].cell)
            bot.travel(map, rows[1].cell)
        end
    end
    local searched_area, searched, unreachable = nil, {}, {}
    local travel_fails = {}
    local room_retries = 0
    local deaths = 0
    while true do
        local have = hunt_count(drop, opts.temp)
        local party_done = false
        if opts.helper then
            if bot.party.quest.membersHave(drop, target) then return finish(true) end
        elseif have >= target then
            party_done = bot.party.huntDone(drop, target)
            if party_done then return finish(true) end
        end
        -- Caller predicate (a side quest coming ready, say): stop here,
        -- between kills, and let the caller act before resuming. A host
        -- that already holds the target while party members are still
        -- short does not stop here: keeping the hunt running is what
        -- lets those members land their own hit on the monster (see
        -- attackBlocked), and huntDone above is the barrier that ends
        -- the hunt for them. Without this the caller would turn the
        -- host's quest in and abandon the members it was hunting for.
        if not opts.helper and opts.stop_when
            and not (have >= target and not party_done)
            and opts.stop_when() then
            return finish(true, "ready")
        end
        -- A quest-gated drop only lands while its quest is accepted. When
        -- the quest goes away mid-hunt (a cutscene or dialogue can turn it
        -- in itself), the count can never rise, so stop instead of
        -- grinding respawns forever. A helper host's quest is completed,
        -- not accepted, and its members' drops are what count.
        if not opts.helper and opts.quest and opts.quest.isAccepted
            and not opts.quest.isAccepted() then
            return finish(false, "quest " .. tostring(opts.quest.id)
                .. " is no longer accepted, so " .. tostring(drop)
                .. " cannot drop")
        end
        if timeout and engine.now() - started >= timeout then
            return finish(false, "hunt timed out: " .. tostring(drop)
                .. " at " .. have .. "/" .. target)
        end
        local area = engine.player.area
        if area ~= searched_area then
            searched_area = area
            searched = {}
            unreachable = {}
            travel_fails = {}
            room_retries = 0
        end
        local acted = false
        local here = bot.cell()
        if here ~= nil and not searched[here] then
            local scan = bot.monsterDrops.scan()
            if scan.complete then
                searched[here] = true
            elseif scan.aborted then
                engine.wait(100)
            else
                return finish(false, "hunt " .. tostring(drop)
                    .. ": drop tables incomplete in cell " .. here
                    .. " (" .. #scan.unknown .. " types unanswered)")
            end
        end
        if here ~= nil and not searched[here] then
            -- The scan aborted on a room change; the next pass rescans.
        else
            local spot = bot.monsterDrops.where(drop)
            local chosen = nil
            for _, entry in ipairs(spot.cells or {}) do
                if not unreachable[entry.cell] then
                    if not opts.monster then
                        chosen = entry
                        break
                    end
                    for _, candidate in ipairs(entry.monsters) do
                        if candidate.name:lower() == tostring(opts.monster):lower() then
                            chosen = entry
                            break
                        end
                    end
                    if chosen then break end
                end
            end
            if chosen then
                acted = true
                local map = opts.map or engine.player.map
                local stuck = map ~= nil and bot.cell() ~= chosen.cell
                    and bot.travel(map, chosen.cell) == false
                if stuck then
                    -- A cell the walk and the transfer both refuse: retry
                    -- a few passes first (a frozen host client fails every
                    -- travel), then stop ranking it so the search moves on.
                    travel_fails[chosen.cell] = (travel_fails[chosen.cell] or 0) + 1
                    if travel_fails[chosen.cell] >= TRAVEL_FAIL_LIMIT then
                        unreachable[chosen.cell] = true
                    end
                    engine.wait(250)
                else
                    local target_name = nil
                    for _, candidate in ipairs(chosen.monsters) do
                        if not opts.monster
                            or candidate.name:lower() == tostring(opts.monster):lower() then
                            if bot.monster(candidate.name, chosen.cell) then
                                target_name = candidate.name
                                break
                            end
                        end
                    end
                    if target_name == nil then
                        engine.wait(250)
                    else
                        local remaining = timeout and (timeout - (engine.now() - started)) or nil
                        local result = bot.kill(target_name,
                            { timeout = remaining, stop_on_death = true })
                        bot.drop.pickup({ drop })
                        local now_have = hunt_count(drop, opts.temp)
                        if now_have > have then
                            deaths = 0
                            engine.log("hunt", tostring(drop), now_have .. "/" .. target)
                        elseif result == "player_dead" then
                            -- Revival puts the account back at the
                            -- room entry and this loop walks in again;
                            -- a few deaths with no drop landed means
                            -- the monster cannot be killed as geared,
                            -- not a slow drop. Stop and say so instead
                            -- of grinding respawns until the timeout.
                            deaths = deaths + 1
                            if deaths >= 3 then
                                return finish(false, "hunting " .. tostring(drop)
                                    .. " at " .. have .. "/" .. target
                                    .. ": died " .. deaths
                                    .. " times without progress (bring a stronger"
                                    .. " or solo class, or a higher level)")
                            end
                            engine.wait(250)
                        elseif result ~= "killed" then
                            engine.wait(250)
                        end
                    end
                end
            else
                local next_cell = nil
                for _, cell in ipairs(monster_cells()) do
                    if not searched[cell] and not unreachable[cell] then
                        next_cell = cell
                        break
                    end
                end
                if next_cell == nil then
                    -- No placements (or the wrong map entirely) means the
                    -- room itself went away mid-hunt: the host client
                    -- dropped back to the login screen, or a cutscene
                    -- blanked the map. That is not a searched room coming
                    -- up empty, so rejoin the hunt's map and look again a
                    -- few times before reporting that nothing drops here.
                    if opts.map and room_retries < 3
                        and (#monster_cells() == 0
                            or not sameMap(engine.player.map, opts.map)) then
                        room_retries = room_retries + 1
                        pcall(bot.travel, opts.map)
                        engine.wait(250)
                    elseif opts.monster then
                        return finish(false, "hunt " .. tostring(drop) .. ": "
                            .. tostring(opts.monster) .. " does not drop it in this room")
                    else
                        return finish(false, "hunt " .. tostring(drop)
                            .. ": nothing obtainable drops it anywhere in this room (quest accepted?)")
                    end
                end
                -- Walking there is what lets the next pass scan it: the cell
                -- is only marked searched once its scan is done, so a move
                -- that fails is retried instead of skipped.
                acted = true
                local map = opts.map or engine.player.map
                if next_cell ~= nil
                    and (map == nil or bot.travel(map, next_cell) == false) then
                    travel_fails[next_cell] = (travel_fails[next_cell] or 0) + 1
                    if travel_fails[next_cell] >= TRAVEL_FAIL_LIMIT then
                        unreachable[next_cell] = true
                    end
                end
            end
        end
        if not acted then engine.wait(100) end
    end
end

-- Respawn
--
-- Death is a pause, not an end: the client counts ten seconds down and then
-- asks the server for resPlayerTimed (World.showResCounter -> resPlayer). A
-- headless account has no client to do it, so the library sends the same
-- packet. bot.checkpoint() remembers where you stand and brings you back after
-- the revival, which covers death in bot.kill, in a travel, or anywhere else.
-- It stays armed, so a second death returns again; bot.checkpoint(nil) forgets
-- it, and so does leaving the room it was armed in.
bot.respawn = {
    countdown = 10000, -- the client's own wait before it asks
    tries = 3,         -- asks before giving up
    retry = 5000,      -- wait for the revival after each ask
    settle = 1000,     -- let the client's own move to the spawn point land
}

local checkpoint
local reviving = false

-- A checkpoint belongs to the room it was armed in. Once the account stands
-- somewhere else, a return trip would drag it back to a map it has left, so
-- the checkpoint goes and a death revives the account where it is. A script
-- that travels arms it again on arrival. The revival's own walk back is
-- exempt: it is already under way.
local function drop_stale_checkpoint()
    if not checkpoint or reviving then return end
    local area = engine.player.area
    if area and not sameMap(area, checkpoint.area) then
        engine.log("checkpoint: dropped, now in " .. tostring(engine.player.map or area))
        checkpoint = nil
    end
end

local function alive()
    local hp = engine.player.hp
    -- Vitals are unknown until the first update; only a reported zero is death.
    return hp == nil or hp > 0
end

-- Waits up to ms for the account to come back to life.
local function wait_alive(ms)
    local spent = 0
    while spent < ms do
        if alive() then return true end
        spent = spent + raw_wait(250)
    end
    return alive()
end

-- resPlayerTimed names the entity the room knows us by, which is the id the
-- client's own counter sends.
local function ask_revive()
    local me
    for _, account in ipairs(engine.party()) do
        if same_name(account.name, engine.player.name) then me = account end
    end
    if not me or not me.ent_id or not engine.player.area then
        engine.log("respawn: no entity id yet")
        return
    end
    local ok, err = pcall(engine.send, "resPlayerTimed", me.ent_id)
    if not ok then note_send_error("respawn", err) end
end

local function go_back(place)
    -- The client moves itself to the spawn point right after the revival
    -- (resTimed); asking to move before that lands would be undone by it.
    raw_wait(bot.respawn.settle)
    if not sameMap(engine.player.area, place.area) then
        join_area(place.area, place.map or place.area)
        wait_map_entered()
    end
    enter_cell(place.area, place.cell, place.pad)
    engine.log("respawn: back at " .. tostring(place.map) .. " " .. tostring(place.cell))
end

-- Remembers where you stand, so a death returns you there. Call it with no
-- argument to arm it and with nil to forget it. It is dropped when the account
-- leaves that room, so arm it after each travel, not before.
function bot.checkpoint(...)
    if select("#", ...) > 0 then
        checkpoint = nil
        return
    end
    local player = engine.player
    if not player.area then
        engine.log("checkpoint: not in a room yet")
        return
    end
    checkpoint = {
        map = player.map,
        area = player.area,
        cell = player.cell,
        pad = player.pad,
    }
    engine.log("checkpoint: " .. tostring(checkpoint.map) .. " " .. tostring(checkpoint.cell))
    return checkpoint
end

-- Waits out a death and comes back, returning to the checkpoint when one is
-- armed. True means the account is alive; false means the server never
-- revived it, so nothing else should run. Every wait tick calls it, so any
-- script gets the revival, and the countdown is spent on raw waits that
-- cannot re-enter it.
function bot.revive()
    drop_stale_checkpoint()
    if alive() then return true end
    if reviving or not engine.player.online then return false end
    reviving = true
    local ok, err = pcall(function()
        engine.log("respawn: dead")
        if is_host() then
            -- The client asks on its own once its counter runs out.
            wait_alive(bot.respawn.countdown + bot.respawn.retry)
        else
            wait_alive(bot.respawn.countdown)
            for _ = 1, bot.respawn.tries do
                if alive() then break end
                ask_revive()
                wait_alive(bot.respawn.retry)
            end
        end
        if not alive() then
            engine.log("respawn: still dead, giving up")
            return
        end
        engine.log("respawn: alive")
        if checkpoint then go_back(checkpoint) end
    end)
    reviving = false
    if not ok then note_send_error("respawn", err) end
    return alive()
end

engine.wait = function(ms)
    pause_for_cutscene()
    if #drop_filters > 0 then
        sweep(drop_match)
    end
    if MINERVA ~= nil and MINERVA.autoRejectDrops then
        for _, item in ipairs(engine.drops()) do
            if not drop_match(item) then reject(item) end
        end
    end
    -- A dead account can neither travel nor fight, so the revival comes first.
    if bot.revive() then
        bot.follow()
    end
    if bot.isLeader() then
        party_quest_touch()
        party_shop.touch()
        bot.party.hunt.touch()
    end
    local elapsed = raw_wait(ms)
    pause_for_cutscene()
    return elapsed
end

-- Combat

bot.combat = {}

local function merge(defaults, opts)
    local merged = {}
    for key, value in pairs(defaults) do merged[key] = value end
    for key, value in pairs(opts or {}) do merged[key] = value end
    return merged
end

-- A query is a monster name, a MonMapID, a function(id, monster), or a row
-- from bot.monster. Rows match by name so a respawn with a new id is found.
local function matcher(query)
    local kind = type(query)
    if kind == "function" then
        return query
    end
    if kind == "number" then
        return function(id) return id == query end
    end
    if kind == "table" then
        if query.name then
            local name = tostring(query.name):lower()
            return function(_, monster) return monster.name:lower() == name end
        end
        if query.id then
            local id = query.id
            return function(key) return key == id end
        end
    end
    local name = tostring(query):lower()
    return function(_, monster) return monster.name:lower() == name end
end

-- Cell nil means the player's cell, "*" means anywhere in the room.
local function in_cell(monster, cell)
    if cell == "*" then return true end
    cell = cell or bot.cell()
    if cell == nil or monster.cell == nil then return true end
    return monster.cell == cell
end

-- A monster row's aura by name, like engine.player.auras.
local function monster_aura(self, name)
    return self.auras[name]
end

local function find_monster(match, cell)
    local found
    for id, monster in pairs(engine.monsters()) do
        if monster.alive and in_cell(monster, cell) and match(id, monster) then
            if not found or id < found.id then
                monster.id = id
                monster.aura = monster_aura
                found = monster
            end
        end
    end
    return found
end

function bot.monster(query, cell)
    return find_monster(matcher(query), cell)
end

-- Host mode goes through the client so it animates and runs its own
-- cooldowns; headless mode injects the gar packet. A cast right after a
-- transfer can refuse while the avatar is still loading (dataLeaf null,
-- Error #1009 on intState): log it once and answer false so the fight
-- retries next tick instead of the script dying on the client error.
function bot.combat.cast(ref, target)
    if is_host() then
        local ok, err = pcall(engine.call, "cast", "", { ref = ref, target = target })
        if ok then return true end
        -- No gar injection fallback on host: bypassing the client desyncs
        -- its target, cooldown and animation state from the server. The
        -- fight loop skips monsters the client cannot cast at instead.
        note_send_error("cast", err)
        return false, err
    end
    engine.cast(ref, target)
    return true
end

-- The potion slot. item is an id or a usable item's name; nil uses whatever
-- is slotted. Answers "sent", "wait" while the client locks the slot after
-- slotting, "cooldown", or "empty" when nothing is slotted.
function bot.combat.potion(item)
    if is_host() then
        return engine.call("potion", "", { item = item })
    end
    return engine.potion(item)
end

-- Casts a skill named or referenced the way rotations name them,
-- resolving the name to its action ref first. For rules polls that
-- cast on their own schedule (a tank's Focus/taunt skill), where the
-- rotation's picker is not the thing choosing.
function bot.combat.castNamed(name, target)
    local row = bot.skill(name):info()
    if not row or not row.reference then
        return false, "no such skill: " .. tostring(name)
    end
    return bot.combat.cast(row.reference, target)
end

function bot.combat.attack(monster)
    if type(monster) ~= "table" or not monster.id then
        monster = bot.monster(monster)
    end
    assert(monster, "no such monster")
    local id = monster.id
    bot.combat.cast("aa", "m:" .. id)
    if is_host() then
        return true
    end
    return engine.player.target == id
end

bot.attack = bot.combat.attack

-- A blocker fight is capped: one that cannot be won should not hold the
-- target for the whole boss timeout. The retry backs off instead.
local BLOCK_FIGHT_TIMEOUT = 15000
local BLOCK_BACKOFF_MAX = 60000

-- The monster a blocker wants dead, or true for a hold-only predicate.
local function blocker_target(blocker)
    if type(blocker) ~= "table" then
        return bot.monster(blocker)
    end
    if blocker.monster then
        return bot.monster(blocker.monster, blocker.cell)
    end
    if blocker.when then
        local hit = blocker.when()
        if type(hit) == "table" and hit.id then return hit end
        if hit then return true end
    end
end

local function run_blocker(blocker, hit)
    local resolve = type(blocker) == "table" and blocker.resolve or nil
    if type(hit) == "table" then
        if resolve then return resolve(hit) end
        local opts = type(blocker) == "table" and blocker.opts or nil
        return bot.combat.kill(hit, merge({ timeout = BLOCK_FIGHT_TIMEOUT }, opts))
    end
    if resolve then return resolve() end
end

-- Attacks a monster until it is gone, through the rotation runner:
-- blockers first each tick, then the class rotation (auto attack when none
-- is registered). Same options and results as bot.combat.fight.
function bot.combat.kill(target, opts)
    if type(target) == "table" and target.target ~= nil then
        target, opts = target.target, target
    end
    return bot.combat.fight(target, opts and opts.rotation, opts)
end

bot.kill = bot.combat.kill

-- Skills

local Skill = {}
Skill.__index = Skill

local function row_of(skills, ref)
    local want = tostring(ref)
    local lower = want:lower()
    for _, row in ipairs(skills) do
        if tostring(row.id) == want or row.reference == want or row.name:lower() == lower then
            return row
        end
    end
end

local function skill_row(ref)
    return row_of(engine.skills(), ref)
end

-- A live view of one skill, by slot number or action ref ("a3").
function bot.skill(ref)
    return setmetatable({ ref = ref }, Skill)
end

function Skill:info()
    return skill_row(self.ref)
end

-- Cooldown ready, as the client sees it. A skill the account has not unlocked
-- yet never is.
function Skill:ready()
    local row = self:info()
    return row ~= nil and row.ready and not row.locked
end

function Skill:remaining()
    local row = self:info()
    return row and row.remaining or 0
end

-- Enough MP for the skill, and the account has unlocked it.
function Skill:affordable()
    local row = self:info()
    if not row then return true end
    if row.locked then return false end
    if row.mp == 0 then return true end
    return (engine.player.mp or 0) >= row.mp
end

-- Rotations

local rotations = {}

local function class_key(class)
    return tostring(class):lower():gsub("[^%w]", "")
end

-- Registers a rotation for a class; fight uses it when none is passed.
function bot.combat.register(class, rotation)
    rotations[class_key(class)] = rotation
end

-- Deterministic role election from the party snapshot: the first
-- class in priority order that anyone is wearing wins (host before
-- headless on ties, then name). Every account computes the same
-- winner from the same snapshot, so duties need no shared-state
-- writes. Rows without a class (older builds) never win.
function bot.party.elect(classes)
    local best, bestRank, bestHost = nil, nil, false
    for _, account in ipairs(engine.party()) do
        if account.class then
            local rank = nil
            for i, wanted in ipairs(classes or {}) do
                if class_key(account.class) == class_key(wanted) then
                    rank = i
                    break
                end
            end
            if rank then
                local isHost = bot.rowIsLeader(account)
                if not best or rank < bestRank
                    or (rank == bestRank and isHost and not bestHost)
                    or (rank == bestRank and isHost == bestHost
                        and tostring(account.name or "")
                            < tostring(best.name or "")) then
                    best, bestRank, bestHost = account, rank, isHost
                end
            end
        end
    end
    return best
end

-- Loads a rotation module and registers it under the class it declares:
-- return { class = "ArchPaladin", rotation = {...} }
function bot.combat.load(path)
    local module = require(path)
    if type(module) == "table" and module.class and module.rotation then
        bot.combat.register(module.class, module.rotation)
        return module.rotation
    end
    return module
end

-- Basic attack, used when the current class has no registered rotation.
local function basic_rotation()
    return "aa"
end

local warned = {}

function bot.combat.rotation(class)
    class = class or engine.player.class
    local rotation = class and rotations[class_key(class)] or nil
    if not rotation and class and not warned[class] then
        warned[class] = true
        engine.log("no rotation registered for class " .. class .. ", using auto attack")
    end
    return rotation or basic_rotation
end

-- The loader scans the scripts tree for `--- autoload: <class>` headers and
-- hands the result in as MINERVA.autoload (one file per class). Register each
-- one now; a broken file logs and does not stop the others.
for class, path in pairs((MINERVA or {}).autoload or {}) do
    local ok, module = pcall(require, path)
    if not ok then
        engine.log("autoload " .. path .. " failed: " .. tostring(module))
    else
        local rotation = type(module) == "table" and module.rotation or module
        bot.combat.register(class, rotation)
    end
end

-- JSON rotations arrive validated, as rule tables keyed by class. The loader
-- refuses a class claimed twice, so no class is in both tables.
for class, rotation in pairs((MINERVA or {}).rotations or {}) do
    bot.combat.register(class, rotation)
end

-- Combat rules
--
-- A rule module answers one monster's mechanics:
--   return { reactions = { { text = "...", action = fn } }, blockers = { ... } }
-- bot.combat.rules publishes a module path for a monster in the party's shared
-- table, so every account's fight against that monster picks the rules up. Each
-- Lua state requires the module itself on its first engagement, because a
-- function cannot cross into another state. A module that does not load is
-- reported once and the fight goes on without it.
local rule_modules = {}

local function rules_key(monster)
    local name = type(monster) == "table" and monster.name or monster
    return "rules:" .. tostring(name):lower()
end

function bot.combat.rules(monster, path)
    if path == nil then
        engine.shared.clear(rules_key(monster))
        return
    end
    assert(type(path) == "string", "combat rules take a module path")
    engine.shared.set(rules_key(monster), path)
end

local function combat_rules(monster)
    local path = monster and monster.name and engine.shared.get(rules_key(monster))
    if type(path) ~= "string" then return nil end
    local module = rule_modules[path]
    if module == nil then
        local ok, loaded = pcall(require, path)
        module = ok and loaded or false
        if type(module) ~= "table" then
            module = false
            engine.log("combat rules " .. path .. " failed: " .. tostring(loaded):match("^[^\n]*"))
        end
        rule_modules[path] = module
    end
    return module or nil
end

-- Pauses casting and following for ms, so a reaction's move or potion has time
-- to land.
function bot.combat.hold(ms)
    hold_until = math.max(hold_until, engine.now() + (ms or 0))
end

-- Whether the current target is aimed at this account. The server's
-- target list holds names or entity ids (party_target matches both);
-- my entity id comes from my own party row, as the player proxy has
-- no ent_id field.
local function focused_on_me()
    local target = bot.target
    if not target or not target.targets then return false end
    local name = engine.player.name
        and tostring(engine.player.name):lower() or nil
    local ent = nil
    if name then
        for _, account in ipairs(engine.party()) do
            if account.name and tostring(account.name):lower() == name then
                ent = account.ent_id
                break
            end
        end
    end
    for _, entry in ipairs(target.targets) do
        if name and tostring(entry):lower() == name then return true end
        if ent ~= nil and tonumber(entry) == ent then return true end
    end
    return false
end

-- Whether the current target is aimed at this account. Exported for
-- rules polls and blockers that only the focused account should
-- answer (a tank re-taunting, a barrier timed to the hit that lands).
function bot.targetingMe()
    return focused_on_me()
end

local function condition(when)
    if type(when) == "function" then return when() end
    if type(when) ~= "table" then return true end
    -- A list of condition objects: every one must hold. It is how a rule
    -- states two things about the same kind of state, like two auras absent.
    if when[1] ~= nil then
        for _, part in ipairs(when) do
            if not condition(part) then return false end
        end
        return true
    end
    local player = engine.player
    for key, value in pairs(when) do
        if key == "hp_below" then
            if not (player.hp_max and player.hp and player.hp < player.hp_max * value) then
                return false
            end
        elseif key == "hp_above" then
            if not (player.hp_max and player.hp and player.hp >= player.hp_max * value) then
                return false
            end
        elseif key == "mp_below" then
            if not (player.mp_max and player.mp and player.mp < player.mp_max * value) then
                return false
            end
        elseif key == "mp_above" then
            if not (player.mp_max and player.mp and player.mp >= player.mp_max * value) then
                return false
            end
        elseif key == "self_aura" then
            if not player.auras[value] then return false end
        elseif key == "self_aura_missing" then
            if player.auras[value] then return false end
        elseif key == "target_aura" then
            if not (bot.target and bot.target.auras[value]) then return false end
        elseif key == "target_aura_missing" then
            if bot.target and bot.target.auras[value] then return false end
        elseif key == "self_aura_stacks" then
            for name, least in pairs(value) do
                local aura = player.auras[name]
                if not aura or (aura.stacks or 0) < least then return false end
            end
        elseif key == "target_aura_stacks" then
            for name, least in pairs(value) do
                local aura = bot.target and bot.target.auras[name]
                if not aura or (aura.stacks or 0) < least then return false end
            end
        elseif key == "self_aura_remaining" then
            for name, within in pairs(value) do
                local aura = player.auras[name]
                if not aura or not aura.end_ms or aura.end_ms - engine.now() > within then
                    return false
                end
            end
        elseif key == "target_aura_remaining" then
            for name, within in pairs(value) do
                local aura = bot.target and bot.target.auras[name]
                if not aura or not aura.end_ms or aura.end_ms - engine.now() > within then
                    return false
                end
            end
        elseif key == "target_hp_below" then
            if not (bot.target and bot.target.hp_max
                and bot.target.hp < bot.target.hp_max * value) then
                return false
            end
        elseif key == "targeting_me" then
            if focused_on_me() ~= (value and true or false) then
                return false
            end
        elseif key == "skill_ready" then
            if not bot.skill(value):ready() then return false end
        elseif key == "skill_affordable" then
            if not bot.skill(value):affordable() then return false end
        else
            error("unknown rotation condition: " .. tostring(key), 3)
        end
    end
    return true
end

-- A rotation is a function returning the next skill ref, or a list of
-- { skill = ref, when = {...} } rules tried in order. The returned function
-- takes an optional set of refs to skip, so a caller can fall through to a
-- lower rule when the preferred skill cannot be used right now.
function bot.combat.compile(rotation)
    if type(rotation) ~= "table" then return rotation end
    return function(skip)
        for _, rule in ipairs(rotation) do
            if (rule.when == nil or condition(rule.when))
                and not (skip and skip[rule.skill]) then
                return rule.skill
            end
        end
    end
end

local FIGHT_DEFAULTS = {
    timeout = 120000,
    tick = 100,
    gcd = 1500,
    debounce = 500,
    blocker_backoff = 5000,
}

-- The client's own gate for one action (World.actionTimeCheck): an auto action
-- waits only on its own cooldown, any other action also waits out the global
-- cooldown since the last non-auto cast. Haste shortens both cooldowns.
local last_cast_ms = -math.huge
local unknown_refs = {}

local function effective_gcd(gcd)
    local haste = engine.player.haste or 0
    if haste < -1 then
        haste = -1
    elseif haste > 0.5 then
        haste = 0.5
    end
    return math.floor(gcd * (1 - haste) + 0.5)
end

local function castable(ref, row, gcd)
    if row then
        if row.passive or row.locked or not row.ready then return false end
        if row.mp and row.mp > 0 and (engine.player.mp or 0) < row.mp then return false end
        if row.auto then return true end
    elseif ref ~= "aa" then
        -- A class that has not reported the action cannot cast it.
        return false
    end
    return engine.now() - last_cast_ms >= gcd
end

local function note_cast(row)
    if not (row and row.auto) then last_cast_ms = engine.now() end
end

-- The first rotation rule that can be cast right now, as the ref to send plus
-- its skill row (nil for an auto attack the class has not reported). Falls
-- through rules whose skill is cooling, out of mana, or waiting out the global
-- cooldown, and rules naming a skill this class does not have, logged once per
-- ref: a rotation shared by class variants may name a skill only one variant
-- has (Master of Moglins and its dark twin spell their payoff differently).
local function next_cast(compiled, base_gcd)
    local gcd = effective_gcd(base_gcd)
    local pick = type(compiled) == "function" and compiled or function() return compiled end
    local skills = engine.skills()
    local skip
    for _ = 1, 8 do
        local ref = pick(skip)
        if ref == nil then return nil end
        local row = row_of(skills, ref)
        if not row and ref ~= "aa" and not unknown_refs[ref] then
            unknown_refs[ref] = true
            engine.log("no such skill: " .. tostring(ref))
        end
        if castable(ref, row, gcd) then return ref, row end
        skip = skip or {}
        skip[ref] = true
    end
end

-- Waits out the global cooldown. The first gar (target set or cooldown
-- started) confirms the cast, then the rest of the cooldown is filled.
local function wait_gcd(ref, target_id, base_gcd, tick)
    local gcd = effective_gcd(base_gcd)
    local started = engine.now()
    local confirm = started + math.min(gcd, 1000)
    while engine.now() < confirm do
        if engine.player.target == target_id then break end
        if ref ~= "aa" then
            local skill = bot.skill(ref)
            if skill:info() and skill:remaining() > 0 then break end
        end
        engine.wait(tick)
    end
    local left = gcd - (engine.now() - started)
    if left > 0 then engine.wait(left) end
end

-- The newest combat event this state has answered. Events carry a sequence
-- number that never repeats, so the cursor survives the capped history
-- dropping its oldest entries. It starts at whatever the room already held
-- when the library loaded: a script answers what arrives from here on, not the
-- room's past.
local function newest_seq()
    local newest = engine.combat.recent(1)[1]
    return newest and newest.seq or -1
end

local event_cursor = newest_seq()

-- The events that arrived since the last call, oldest first. Each one is handed
-- out once per account: a fight and the party loop share the cursor.
local function new_events()
    local fresh = {}
    for _, event in ipairs(engine.combat.recent()) do
        if event.seq > event_cursor then
            event_cursor = event.seq
            fresh[#fresh + 1] = event
        end
    end
    return fresh
end

local function run_reactions(reactions, events)
    for _, event in ipairs(events) do
        for _, reaction in ipairs(reactions) do
            if reaction.text and event.msg and event.msg:find(reaction.text, 1, true) then
                if reaction.action then reaction.action(event) end
            end
        end
    end
end

-- Fights a target with a rotation until it is gone. rotation is a function
-- or a rule table; it defaults to the one registered for the current class.
-- opts: timeout, tick, gcd, reactions = { { text = "...", action = fn } },
-- blockers = { ... }. Reactions and blockers the caller did not pass come from
-- the rules registered for the monster.
-- Returns "killed", "target_lost", "player_dead" or "timeout".
function bot.combat.fight(target, rotation, opts)
    if type(target) == "table" and target.target ~= nil then
        target, opts = target.target, target
    end
    opts = merge(FIGHT_DEFAULTS, opts)
    local spec = rotation or bot.combat.rotation()
    if type(spec) == "string" then
        spec = bot.combat.load(spec)
    end
    assert(spec, "no rotation given or registered for this class")
    local compiled = bot.combat.compile(spec)
    -- Without an explicit rotation, a class change mid-fight switches it.
    local dynamic = rotation == nil
    local match = matcher(target)
    -- Monsters the client cannot cast at (no movie placed for the roster
    -- entry) are skipped for the rest of this fight instead of being
    -- re-picked every tick while castable ones stand by.
    local failed_casts = {}
    local base_match = match
    match = function(id, monster)
        return failed_casts[id] ~= true and base_match(id, monster)
    end
    local blocked_until = {}
    local blocked_failed = {}
    local started = engine.now()
    local seen = false
    hold_until = 0
    -- Stay on the target picked until it dies: re-running find_monster each
    -- tick would switch away as soon as a lower-id matching monster respawns.
    local target_id
    -- The target may die and respawn before the loop samples it again; the
    -- respawn counter says the instance fought is gone.
    local spawns
    local function find_target()
        if target_id ~= nil then
            local current = engine.monsters()[target_id]
            if current and current.alive and in_cell(current)
                and match(target_id, current) then
                current.id = target_id
                current.aura = monster_aura
                return current
            end
            target_id = nil
            spawns = nil
            -- Our target is gone. A stop_on_death fight ends here; a
            -- plain kill may move on to the next monster in the cell.
            if seen and opts.stop_on_death then return nil end
        end
        local monster = find_monster(match)
        if monster then
            target_id = monster.id
            spawns = monster.respawns
        end
        return monster
    end
    while true do
        local monster = find_target()
        if not monster then
            bot.target = nil
            bot.party.quest.fightTarget = nil
            return seen and "killed" or "target_lost"
        end
        if monster.respawns ~= spawns then
            bot.target = nil
            bot.party.quest.fightTarget = nil
            return "killed"
        end
        seen = true
        bot.target = monster
        if bot.isLeader()
            and (not bot.party.quest.fightTarget
                or bot.party.quest.fightTarget.id ~= monster.id) then
            bot.party.quest.fightTarget = { id = monster.id, name = monster.name }
            bot.party.quest.publishTarget()
        end
        local hp = engine.player.hp
        if hp ~= nil and hp <= 0 then
            -- Death is a pause when a checkpoint is armed: wait out the
            -- revival, walk back, and keep fighting. Without one, the caller
            -- decides what "player_dead" means.
            if not checkpoint or not bot.revive() then
                return "player_dead"
            end
        end
        local spent = engine.now() - started
        if opts.timeout and spent >= opts.timeout then
            return "timeout"
        end
        -- Rules registered for this monster apply unless the caller brought its
        -- own; they are read live, so a rule published mid-fight lands on the
        -- next tick.
        local rules = combat_rules(monster)
        local reactions = opts.reactions or (rules and rules.reactions) or {}
        local blockers = opts.blockers or (rules and rules.blockers) or {}
        run_reactions(reactions, new_events())
        -- Blockers outrank the rotation: the target waits while one resolves.
        local blocked = false
        for index, blocker in ipairs(blockers) do
            if spent >= (blocked_until[index] or 0) then
                local hit = blocker_target(blocker)
                if hit then
                    local result = run_blocker(blocker, hit)
                    -- Time from after the blocker fight, not before it: the
                    -- fight may have taken seconds.
                    local after = engine.now() - started
                    if result == "timeout" then
                        local failures = (blocked_failed[index] or 0) + 1
                        blocked_failed[index] = failures
                        local delay = math.floor(math.min(
                            opts.blocker_backoff * 2 ^ (failures - 1),
                            math.max(opts.blocker_backoff, BLOCK_BACKOFF_MAX)
                        ))
                        blocked_until[index] = after + delay
                        engine.log(
                            "blocker unresolved (" .. result .. "), target first for " .. delay .. " ms"
                        )
                    else
                        -- Resolved, or nothing to hit: back to the target,
                        -- and the blocker is picked up again if it respawns.
                        blocked_failed[index] = nil
                        blocked_until[index] = after + opts.debounce
                    end
                    blocked = true
                    break
                end
            end
        end
        if dynamic then
            local current = bot.combat.rotation()
            if current ~= spec then
                spec = current
                compiled = bot.combat.compile(spec)
            end
        end
        if blocked then
            engine.wait(opts.tick)
        elseif bot.party.quest.attackBlocked(monster) then
            -- A finished quest account waits for the members still
            -- farming this quest to engage the monster first.
            engine.wait(opts.tick)
        elseif engine.now() < hold_until then
            engine.wait(math.min(hold_until - engine.now(), opts.tick))
        else
            local ref, row = next_cast(compiled, opts.gcd)
            if ref == nil then
                engine.wait(opts.tick)
            else
                -- Names and slots resolve to the action ref the client sends.
                local action = row and row.reference or ref
                -- Untargeted casts (opts.untargeted) send no target, the
                -- way Skua's AttackWithoutTarget does: the game picks a
                -- target in range itself, which is how dodge-immune
                -- bosses like Azalith's Scythe can be hit at all.
                local castOk, castErr
                if opts.untargeted then
                    castOk, castErr = bot.combat.cast(action, nil)
                else
                    castOk, castErr = bot.combat.cast(action, "m:" .. monster.id)
                end
                local errText = tostring(castErr)
                if castOk == false and castErr ~= nil
                    and (errText:find("monster movie not ready", 1, true)
                        or errText:find("no avatar", 1, true)) then
                    failed_casts[monster.id] = true
                    -- The next target reads its own respawn baseline.
                    seen = false
                    bot.target = nil
                    engine.wait(opts.tick)
                else
                    note_cast(row)
                    if row and row.auto then
                        -- An auto action is not held by the global cooldown.
                        engine.wait(opts.tick)
                    else
                        wait_gcd(action, monster.id, opts.gcd, opts.tick)
                    end
                end
            end
        end
    end
end

-- The monster the party should be fighting. The host's own target comes
-- first; only when the host is on nothing does a follower defend itself, and
-- only against a monster the server says is targeting one of our accounts, so
-- the party never pulls something the host has not engaged. A server target
-- list holds names or entity ids, so both are matched. Quest members still
-- farming the shared quest are the exception: they engage on their own (see
-- the fallback below) so a finished account holding its casts is never the
-- thing blocking the fight from starting.
local function party_target()
    local host = host_row()
    local same_area = host and host.online and sameMap(engine.player.area, host.area)
    -- A MonMapID means nothing outside the host's own room, so mirroring
    -- waits until we stand in the same area.
    if same_area and host.target then
        local monster = bot.monster(host.target)
        if monster then return monster end
    end
    -- Don't re-engage monsters and keep intState hot while trying to catch up
    -- to a live host on another map or cell (still defend while host is on
    -- Enter/reviving).
    if host and host.online and host.area then
        if not same_area then return nil end
        if engine.role() == "follow" and host.cell ~= nil
            and engine.player.cell ~= host.cell
            and not sameMap(host.cell, ENTRY_CELL) then
            return nil
        end
    end
    -- A quest member still farming this quest engages on its own instead
    -- of waiting for the host to hit first: finished accounts hold their
    -- casts until a working member is on the monster, so if nobody starts
    -- the fight the whole party stands idle. It engages the monster the
    -- host fight is on (published in the host quest record), never just
    -- the nearest living monster: an unrelated pick wastes the hold and
    -- can pull a fight the quest does not need.
    if engine.role() == "quest" and party_help_phase then
        local spec = party_quest_read()
        local record = spec and spec.host
            and engine.shared.get(party_quest_key(spec.id, spec.host))
        if type(record) == "table" then
            if type(record.target) == "number" then
                local monster = bot.monster(record.target)
                if monster then return monster end
            end
            if record.targetName then
                local monster = bot.monster(record.targetName)
                if monster then return monster end
            end
        end
    end
    local names, ids = {}, {}
    for _, account in ipairs(engine.party()) do
        if account.name then names[account.name:lower()] = true end
        if account.ent_id then ids[account.ent_id] = true end
    end
    return find_monster(function(_, row)
        for _, target in ipairs(row.targets or {}) do
            if names[tostring(target):lower()] then return true end
            local id = tonumber(target)
            if id and ids[id] then return true end
        end
        return false
    end)
end

-- Party combat: one cast step against the monster the party should be
-- fighting, the host's target or whatever is attacking us. Follow role only,
-- and only from bot.partyLoop(), so quest and solo scripts keep owning their
-- own fights. The rotation is resolved on every step, so a class that arrives
-- or changes mid-run is picked up without a reload, and the gate is the
-- client's own: an auto action waits on its cooldown, anything else also waits
-- out the global cooldown. A send that fails is reported once and never
-- unloads the loop, so a dropped connection costs one console line.
function bot.partyAttack()
    if bot.isLeader() then return false end
    if host_in_cutscene() then return false end
    local role = engine.role()
    if role ~= "follow" and not (role == "quest" and party_help_phase) then
        return false
    end
    if party_preparing and not party_help_phase then return false end
    if not engine.player.online then return false end
    local monster = party_target()
    bot.target = monster
    if not monster then return false end
    local hp = engine.player.hp
    if hp ~= nil and hp <= 0 then return false end
    if bot.party.quest.attackBlocked(monster) then return false end
    -- Reactions registered for this monster run here. Blockers do not,
    -- except entries opted in with party = true: a follower mirrors the
    -- host's target, so it never pulls a monster the host has not
    -- engaged, but a hold/poll predicate (no monster, no resolve) only
    -- ever pauses or side-effects, which is safe to run for followers.
    local events = new_events()
    local rules = combat_rules(monster)
    if rules and rules.reactions then run_reactions(rules.reactions, events) end
    if rules and rules.blockers then
        for _, blocker in ipairs(rules.blockers) do
            if type(blocker) == "table" and blocker.party and blocker.when
                and blocker.when() == true then
                return false
            end
        end
    end
    if engine.now() < hold_until then return false end
    local ref, row = next_cast(bot.combat.compile(bot.combat.rotation()), FIGHT_DEFAULTS.gcd)
    if ref == nil then return false end
    local called, castOk = pcall(bot.combat.cast, row and row.reference or ref, "m:" .. monster.id)
    if not called then
        note_send_error("party attack", castOk)
        return false
    end
    if castOk == false then return false end
    last_send_error = nil
    note_cast(row)
    return true
end
