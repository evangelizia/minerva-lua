-- bot.lua: the shared helper layer over engine.*.
-- Loaded before every script from files/scripts/lib/bot.lua.

bot = {}

local function is_host()
    return engine.player.mode == "host"
end

-- Quests

function bot.getQuests(ids)
    engine.send("getQuests", table.unpack(ids or {}))
end

function bot.getQuests2(ids)
    engine.send("getQuests2", table.unpack(ids or {}))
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

    function q.isUnlocked()
        local data = q.data()
        return data ~= nil and data.slot ~= nil
            and (engine.questSlots()[data.slot] or 0) >= (data.value or 0)
    end

    function q.ensureKnown()
        if q.data() then return end
        bot.getQuests({ id })
        engine.waitUntil(function() return q.data() ~= nil end, 5000)
    end

    function q.accept()
        if q.isAccepted() then return true end
        q.ensureKnown()
        if not q.isUnlocked() then return false end
        engine.send("acceptQuest", id)
        engine.waitUntil(function() return q.isAccepted() end, 5000)
        return true
    end

    function q.turnIn()
        engine.send("tryQuestComplete", id, -1, false, 1, "wvz")
        engine.waitUntil(function() return q.status() == "completed" end, 5000)
        return true
    end

    return q
end

-- Movement

local function sameMap(a, b)
    return a ~= nil and b ~= nil and a:lower() == b:lower()
end

-- The client locks joins for 3 s (world.lock.tfer); pace ourselves too so a
-- headless run does not hammer the server.
local JOIN_COOLDOWN = 3000
local ENTRY_CELL = "Enter"
local ENTRY_PAD = "Spawn"
local last_join = -JOIN_COOLDOWN

local function join_ready_in()
    if is_host() then
        local lock = engine.call("get", "world.lock.tfer")
        if lock then
            return math.max(0, (lock.cd or 0) - (engine.now() - (lock.ts or 0)))
        end
    end
    return math.max(0, JOIN_COOLDOWN - (engine.now() - last_join))
end

function bot.move(cell, pad, timeout)
    pad = pad or engine.resolvePad(cell) or ""
    if is_host() then
        engine.call("call", "world.moveToCell", { cell, pad })
    else
        engine.send("moveToCell", cell, pad)
    end
    local spent = 0
    timeout = timeout or 5000
    while engine.player.cell ~= cell do
        if spent >= timeout then return false end
        spent = spent + engine.wait(100)
    end
    return true
end

local function join_map(map)
    local wait = join_ready_in()
    if wait > 0 then engine.wait(wait) end
    last_join = engine.now()
    -- Enter/Spawn is the client's normal entry; an empty cell joins at the
    -- server's default and can land centered.
    if is_host() then
        engine.call("call", "world.gotoTown", { map, ENTRY_CELL, ENTRY_PAD })
    else
        engine.send("cmd", "tfer", engine.player.name, map, ENTRY_CELL, ENTRY_PAD)
    end
    engine.waitUntil(function() return sameMap(engine.player.map, map) end, 20000)
    engine.log("travel " .. map .. ": joined, waiting for the room")
end

-- The map name arrives with moveToArea, before the client has finished
-- loading the room. A transfer or walk sent meanwhile restarts the load and
-- keeps the screen black, so host mode waits for the client's own flag.
local function wait_map_entered()
    if not is_host() then return end
    local spent = 0
    while engine.call("get", "world.mapEntered") ~= true do
        if spent >= 15000 then return end
        spent = spent + engine.wait(250)
    end
    engine.log("travel: room entered after " .. spent .. " ms")
end

local function resolved_pad(cell, requested)
    local ok, resolved = pcall(engine.resolvePad, cell, requested)
    return ok and resolved or nil
end

function bot.travel(map, cell, pad)
    if not sameMap(engine.player.map, map) then
        -- Join the map alone: a cell without its pad drops the avatar at
        -- stage center, which is often clipped. The pad for the cell can only
        -- resolve once the map's SWF is here.
        join_map(map)
        wait_map_entered()
    end
    if not cell or engine.player.cell == cell then
        return
    end
    engine.waitUntil(function() return resolved_pad(cell, pad) ~= nil end, 15000)
    pad = pad or resolved_pad(cell)
    engine.log("travel " .. map .. ": entering " .. cell .. " on pad " .. tostring(pad))
    -- Walking is cheap when the cell allows it; locked boss cells only open
    -- to a transfer, which is also how the join got here.
    if bot.move(cell, pad, 2000) then
        return
    end
    engine.log("travel " .. map .. ": walk refused, transferring")
    local wait = join_ready_in()
    if wait > 0 then engine.wait(wait) end
    last_join = engine.now()
    if is_host() then
        engine.call("call", "world.gotoTown", { map, cell, pad })
    else
        engine.send("cmd", "tfer", engine.player.name, map, cell, pad)
    end
    engine.waitUntil(function() return engine.player.cell == cell end, 10000)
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
    cell = cell or engine.player.cell
    if cell == nil or monster.cell == nil then return true end
    return monster.cell == cell
end

local function find_monster(match, cell)
    local found
    for id, monster in pairs(engine.monsters()) do
        if monster.hp > 0 and in_cell(monster, cell) and match(id, monster) then
            if not found or id < found.id then
                monster.id = id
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
-- cooldowns; headless mode injects the gar packet.
function bot.combat.cast(ref, target)
    if is_host() then
        engine.call("cast", "", { ref = ref, target = target })
    else
        engine.cast(ref, target)
    end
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

local KILL_DEFAULTS = {
    timeout = 120000,
    tick = 100,
    gcd = 1500,
    debounce = 500,
}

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
        return bot.combat.kill(hit, type(blocker) == "table" and blocker.opts or nil)
    end
    if resolve then return resolve() end
end

-- Attacks a monster until it is gone. Blockers are checked first each tick:
-- a string or { monster = q, cell = c } kills that monster before the target,
-- { when = fn, resolve = fn } holds or resolves while fn is truthy.
function bot.combat.kill(target, opts)
    if type(target) == "table" and target.target ~= nil then
        target, opts = target.target, target
    end
    opts = merge(KILL_DEFAULTS, opts)
    local match = matcher(target)
    local spent = 0
    local next_attack = 0
    local blocked_until = {}
    local seen = false
    while true do
        local monster = find_monster(match)
        if not monster then
            return seen and "killed" or "target_lost"
        end
        seen = true
        local hp = engine.player.hp
        if hp ~= nil and hp <= 0 then
            return "player_dead"
        end
        if spent >= opts.timeout then
            return "timeout"
        end
        local blocked = false
        for index, blocker in ipairs(opts.blockers or {}) do
            if spent >= (blocked_until[index] or 0) then
                local hit = blocker_target(blocker)
                if hit then
                    run_blocker(blocker, hit)
                    blocked_until[index] = spent + opts.debounce
                    blocked = true
                    break
                end
            end
        end
        if not blocked and spent >= next_attack then
            bot.combat.attack(monster)
            next_attack = spent + opts.gcd
        end
        spent = spent + engine.wait(opts.tick)
    end
end

bot.kill = bot.combat.kill
