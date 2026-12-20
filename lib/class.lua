-- class.lua: shared helpers for class acquire scripts (bots/class/*).
-- Functions answer true, or false and why; callers print with their own
-- label.
--
--   local Class = require("lib.class")
--   Class.runQuest(id, steps, opts)
--   Class.equipClass(name)
--   Class.wornClassName()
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

local function isWornClass(name)
    if nameKey(bot.player.class) == nameKey(name) then return true end
    local wornName = M.wornClassName()
    return wornName ~= nil and nameKey(wornName) == nameKey(name)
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
    for _, step in ipairs(steps or {}) do
        local ok, err
        if step.run then
            ok, err = step.run()
        elseif step.collect then
            ok, err = Shared.collectMapItems(step.map, step.collect)
        else
            ok, err = Shared.huntItem(step.map, step, { timeout = false })
        end
        if not ok then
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

-- Equips a named class (in the bag, or banked: banked copies are drawn
-- first) and waits until it is the worn class.
function M.equipClass(name)
    if isWornClass(name) then return true end
    if bot.inventory.count(name) == 0 then
        bot.inventory.ensureBank()
        if bot.inventory.count(name, "bank") > 0 then
            Shared.withdrawBank(name)
        end
    end
    local called, ok, err = pcall(bot.inventory.equip, name)
    if not called then
        return false, "could not equip " .. name .. ": " .. tostring(ok)
    end
    if ok == false then
        return false, "could not equip " .. name .. ": " .. tostring(err)
    end
    local spent = 0
    while not isWornClass(name) do
        if spent >= 10000 then
            return false, name .. " did not become the equipped class"
        end
        spent = spent + bot.wait(250)
    end
    return true
end

return M
