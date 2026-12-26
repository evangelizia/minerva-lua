-- class.lua: shared helpers for class acquire scripts (bots/class/*).
-- Functions answer true, or false and why; callers print with their own
-- label.
--
--   local Class = require("lib.class")
--   Class.runQuest(id, steps, opts)
--   Class.equipClass(name, itemId?)
--   Class.useSet(role)
--   Class.wornClassName()
--   Class.classPoints(name, itemId?)
--   Class.isRank10(name, itemId?)
--
-- runQuest runs one quest: accept, then its steps in order (hunts,
-- collects, or a `run` function), then turn it in. Hunts never time out:
-- class chains are long with low-rate drops, and a timed-out hunt would
-- abandon the quest mid-way. opts: choice (turn-in reward pick, default
-- the quest's first offered choice), times (turn-in count),
-- register_rewards, waitChain (default true: wait for the chain slot to
-- advance after turn-in), skipCompleted (default true: a chain-completed
-- quest is already done; false forces the run, for quests whose unlock
-- shares the slot value their completion also sets), afterTurnIn(q,
-- choice) called between turn-in and the chain wait.

local Shared = require("lib.shared")

local M = {}

local RANK_10_CP = 302500

local function nameKey(text)
    return tostring(text or ""):lower()
end

-- The worn class item's name, from our own inventory. This is the class
-- actually worn, even before bot.player.class has been established.
function M.wornClassName()
    local worn = engine.inventory.equipped["ar"]
    if not worn then return nil end
    local name = engine.inventory.nameOf(worn.item_id)
    if name == nil or name == "" then return nil end
    return name
end

local function isWornClass(name, itemId)
    if itemId then
        local worn = engine.inventory.equipped["ar"]
        if worn and worn.item_id == itemId then return true end
    end
    if name ~= nil and name ~= "" then
        if nameKey(bot.player.class) == nameKey(name) then return true end
        local wornName = M.wornClassName()
        if wornName ~= nil and nameKey(wornName) == nameKey(name) then return true end
    end
    return false
end

local function waitOutOfCombat(timeout)
    local waited = 0
    local limit = timeout or 15000
    while engine.player.state == 2 do
        if waited >= limit then
            return false, "still in combat"
        end
        waited = waited + bot.wait(250)
    end
    return true
end

function M.runQuest(id, steps, opts)
    opts = opts or {}
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if opts.skipCompleted ~= false and Shared.chainCompleted(q) then
        return true
    end
    local accepted, acceptErr = Shared.acceptQuest(id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. id .. " did not accept: "
                .. tostring(acceptErr)
        end
        return true
    end
    q = accepted
    if accepted.isAccepted and not accepted.isAccepted() then
        return false, "quest " .. id
            .. " accept did not stick (not accepted server-side)"
    end
    for _, step in ipairs(steps or {}) do
        local ok, err
        if step.run then
            ok, err = step.run()
        elseif step.collect then
            ok, err = Shared.collectMapItems(step.map, step.collect)
        else
            -- Pass the quest like Shared.completeQuest does: hunts never
            -- time out here, so without it a quest that leaves the
            -- accepted state mid-hunt (turned in, completed) would grind
            -- its respawn forever waiting for a temp item that can no
            -- longer drop.
            ok, err = Shared.huntItem(step.map, step,
                { timeout = false, quest = q, max_stalls = opts.max_stalls })
        end
        if not ok then
            -- A cutscene or dialogue can finish the quest mid-step (the
            -- Citadel bosses do this, and Nagami does it for 6472): the
            -- temp item stops dropping once the quest is gone, so the
            -- hunt aborts, but the quest is done and needs no turn-in.
            if q.isCompleted() or Shared.chainCompleted(q) then
                return true
            end
            return false, "quest " .. id .. " " .. tostring(err or "step failed")
        end
    end
    local choice = opts.choice
    if choice == nil then choice = q.rewardChoice() end
    local turned, turnErr = Shared.turnIn(q, {
        choice = choice,
        times = opts.times,
        register_rewards = opts.register_rewards,
    })
    if not turned then
        -- The turn-in itself landed but a reward never showed in the bag
        -- (a full bag keeps equipment rewards out): when the quest reads
        -- completed anyway, the step is done and the reward wait is the
        -- only thing that failed.
        if q.isCompleted() or Shared.chainCompleted(q) then
            return true
        end
        return false, "quest " .. id .. " turn-in failed: " .. tostring(turnErr)
    end
    if opts.afterTurnIn then opts.afterTurnIn(q, choice) end
    local data = q.data()
    if opts.waitChain ~= false and data and data.slot and data.slot >= 0
        and not Shared.chainCompleted(q) then
        if not q.waitChain() then
            return false, "quest " .. id .. " did not advance its chain slot"
        end
    end
    return true
end

-- A class item's stack quantity in the bag is its class points, so rank is
-- readable without equipping the class.
function M.classPoints(name, itemId)
    return bot.inventory.count(itemId or name)
end

function M.isRank10(name, itemId)
    return M.classPoints(name, itemId) >= RANK_10_CP
end

-- Equips a named class (optional itemId avoids name collisions) and waits
-- until it is the worn class. Classes cannot be banked in current AQW, but the
-- bank lookup remains as a fallback if a server ever carries one there.
function M.equipClass(name, itemId)
    if isWornClass(name, itemId) then return true end
    local target = itemId or name
    if bot.inventory.count(target) == 0 then
        bot.inventory.ensureBank()
        if bot.inventory.count(target, "bank") > 0 then
            Shared.withdrawBank(target)
        end
    end
    local called, ok, err = pcall(bot.inventory.equip, target)
    if not called then
        return false, "could not equip " .. tostring(name) .. ": " .. tostring(ok)
    end
    if ok == false then
        return false, "could not equip " .. tostring(name) .. ": " .. tostring(err)
    end
    local spent = 0
    while not isWornClass(name, itemId) do
        if spent >= 10000 then
            return false, tostring(name) .. " did not become the equipped class"
        end
        spent = spent + bot.wait(250)
    end
    -- The client repaints its portrait only on a rank change or a
    -- later stat packet, so a same-rank class swap (rank 10 to
    -- rank 10) leaves the old class name and skill icons showing
    -- until then. Repaint both explicitly on the host once the
    -- equip is confirmed; the $path arg resolves to the live
    -- avatar object in the bridge.
    if bot.isHost() then
        pcall(engine.call, "call", "world.updatePortrait",
            { { ["$path"] = "world.myAvatar" } })
        pcall(engine.call, "call", "world.updateActBar", {})
    end
    return true
end

-- Equips the class saved for role ("farm", "solo", "dodge") in MISC -> SETS.
-- Unset or unavailable roles log a note and keep the current class. A client
-- built before engine.sets() has no class sets at all; the swap is skipped
-- there instead of failing the script.
function M.useSet(role)
    local key = tostring(role or ""):lower()
    if key == "" then
        print("class set: empty role, keeping current class")
        return true
    end
    if type(engine.sets) ~= "function" then
        print("class set '" .. key .. "' skipped: this client has no class "
            .. "sets, keeping "
            .. tostring(M.wornClassName() or bot.player.class or "current class"))
        return true
    end
    local calledSets, sets = pcall(engine.sets)
    if not calledSets or type(sets) ~= "table" then
        print("class set '" .. key .. "' skipped: class sets unavailable, keeping "
            .. tostring(M.wornClassName() or bot.player.class or "current class"))
        return true
    end
    local entry = sets[key]
    if not entry or entry.name == nil or entry.name == "" then
        print("class set '" .. key .. "' is unset, keeping "
            .. tostring(M.wornClassName() or bot.player.class or "current class"))
        return true
    end
    if isWornClass(entry.name, entry.item_id) then
        return true
    end
    local target = entry.item_id or entry.name
    if bot.inventory.count(target) == 0 then
        print("class set '" .. key .. "' (" .. tostring(entry.name)
            .. ") is not in bag, keeping "
            .. tostring(M.wornClassName() or bot.player.class or "current class"))
        return false, entry.name .. " is not in bag"
    end
    local calm, calmErr = waitOutOfCombat(15000)
    if not calm then
        print("class set '" .. key .. "': " .. tostring(calmErr)
            .. ", keeping " .. tostring(M.wornClassName() or bot.player.class or "current class"))
        return false, calmErr
    end
    local ok, err = M.equipClass(entry.name, entry.item_id)
    if not ok then
        print("class set '" .. key .. "': " .. tostring(err)
            .. ", keeping " .. tostring(M.wornClassName() or bot.player.class or "current class"))
        return false, err
    end
    return true
end

return M
