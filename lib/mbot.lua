-- mbot.lua: runner for Minerva .mbot documents on the bot helpers.
--
-- A .mbot is a flat JSON step list compiled into a Lua table by the app:
--   local MBOT = { version = 1, name = "...", drops = { ... }, steps = { ... } }
--   require("lib.mbot").run(MBOT)

local Shared = require("lib.shared")

local M = {}

local JUMP_PAUSE_MS = 100
local MAX_FAST_JUMPS = 50
local FAST_JUMP_WINDOW_MS = 2000

local function log(text)
    print("[mbot] " .. tostring(text))
end

local function trim(value)
    if value == nil then return "" end
    return (tostring(value):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function asNumber(value, fallback)
    local n = tonumber(value)
    if n == nil then return fallback end
    return n
end

local function asBool(value, fallback)
    if type(value) == "boolean" then return value end
    if fallback ~= nil then return fallback end
    return false
end

local function sameMap(a, b)
    local left = trim(a):lower():match("^[^-]+") or ""
    local right = trim(b):lower():match("^[^-]+") or ""
    return left ~= "" and left == right
end

local function stepError(index, stepType, message)
    error("mbot step " .. tostring(index) .. " (" .. tostring(stepType) .. "): " .. tostring(message), 0)
end

local function itemCount(item, temp)
    local scope = temp and { temp = true } or nil
    return bot.inventory.count(item, scope)
end

local function collectLabels(steps)
    local labels = {}
    for index, step in ipairs(steps) do
        if type(step) ~= "table" then
            stepError(index, "invalid", "step must be a table")
        end
        if step.type == "label" then
            local name = trim(step.name)
            if name == "" then
                stepError(index, "label", "label name is required")
            end
            if labels[name] ~= nil then
                stepError(index, "label", "duplicate label \"" .. name .. "\"")
            end
            labels[name] = index
        end
    end
    for index, step in ipairs(steps) do
        if step.type == "goto" then
            local target = trim(step.label)
            if target == "" then
                stepError(index, "goto", "target label is required")
            end
            if labels[target] == nil then
                stepError(index, "goto", "unknown label \"" .. target .. "\"")
            end
        end
    end
    return labels
end

local function evalCondition(when, index)
    if when == nil or when == "" then return true end
    if type(when) == "string" then return when == "always" end
    if type(when) ~= "table" then
        stepError(index, "goto", "condition must be a table")
    end
    local kind = trim(when.kind)
    if kind == "" or kind == "always" then
        return true
    elseif kind == "item_below" then
        local item = trim(when.item)
        if item == "" then stepError(index, "goto", "condition item is required") end
        return itemCount(item, asBool(when.temp, false)) < asNumber(when.qty, 1)
    elseif kind == "item_at_least" then
        local item = trim(when.item)
        if item == "" then stepError(index, "goto", "condition item is required") end
        return itemCount(item, asBool(when.temp, false)) >= asNumber(when.qty, 1)
    elseif kind == "quest_ready" then
        local id = asNumber(when.id, 0)
        if id <= 0 then stepError(index, "goto", "condition quest id is required") end
        local q = bot.quest(id)
        q.ensureKnown()
        return q.isReady()
    elseif kind == "quest_accepted" then
        local id = asNumber(when.id, 0)
        if id <= 0 then stepError(index, "goto", "condition quest id is required") end
        local q = bot.quest(id)
        q.ensureKnown()
        return q.isAccepted()
    elseif kind == "quest_completed" then
        local id = asNumber(when.id, 0)
        if id <= 0 then stepError(index, "goto", "condition quest id is required") end
        local q = bot.quest(id)
        q.ensureKnown()
        return q.isCompleted()
    elseif kind == "in_map" then
        local map = trim(when.map)
        if map == "" then stepError(index, "goto", "condition map is required") end
        return sameMap(engine.player.map, map)
    elseif kind == "in_cell" then
        local cell = trim(when.cell)
        if cell == "" then stepError(index, "goto", "condition cell is required") end
        return trim(bot.cell()):lower() == cell:lower()
    elseif kind == "hp_below" then
        local hp = tonumber(engine.player.hp) or 0
        local maxHp = tonumber(engine.player.hp_max) or 0
        if maxHp <= 0 then return false end
        return (hp / maxHp * 100) < asNumber(when.percent, 50)
    else
        stepError(index, "goto", "unknown condition kind \"" .. kind .. "\"")
    end
end

local function normalizeDrops(list)
    local out = {}
    if type(list) ~= "table" then return out end
    for _, entry in ipairs(list) do
        local name = trim(entry)
        if name ~= "" then out[#out + 1] = name end
    end
    return out
end

local function runHunt(step, index, quest)
    local map = trim(step.map)
    local cell = trim(step.cell)
    local pad = trim(step.pad)
    if pad == "" then pad = "Spawn" end
    local monster = trim(step.monster)
    if monster == "" then monster = "*" end
    local item = trim(step.item)
    local qty = asNumber(step.qty, 1)
    local temp = asBool(step.temp, false)
    if map == "" then stepError(index, step.type, "map is required") end
    if item == "" then stepError(index, step.type, "item is required") end
    if not temp then bot.drop.register({ item }) end
    local opts = { temp = temp, timeout = false }
    if quest ~= nil then opts.quest = quest end
    local ok, reason
    if cell ~= "" then
        ok, reason = Shared.huntInCell(map, cell, pad, monster, item, qty, opts)
    else
        ok, reason = Shared.huntMonster(map, monster, item, qty, opts)
    end
    if not ok then
        stepError(index, step.type, reason or ("failed to hunt " .. item))
    end
end

local function resolveChoice(q, rawChoice)
    local choice = asNumber(rawChoice, -1)
    if choice and choice > 0 then return choice end
    if q.rewardChoice then
        local ok, picked = pcall(q.rewardChoice)
        if ok and picked and picked ~= -1 then return picked end
    end
    return nil
end

function M.run(doc)
    if type(doc) ~= "table" then
        error("mbot: document must be a table", 0)
    end
    local steps = doc.steps
    if type(steps) ~= "table" then
        error("mbot: missing steps list", 0)
    end
    local name = trim(doc.name)
    if name == "" then name = "mbot" end

    local labels = collectLabels(steps)
    local drops = normalizeDrops(doc.drops)
    if #drops > 0 then
        bot.drop.register(drops)
        log("registered " .. #drops .. " drop(s)")
    end

    log("starting " .. name .. " (" .. #steps .. " steps)")

    local pc = 1
    local loop = asBool(doc.loop, false)
    local jumpCounts = {}

    while pc <= #steps do
        local step = steps[pc]
        local kind = trim(step.type)

        if kind == "label" then
            pc = pc + 1
        elseif kind == "join" then
            local map = trim(step.map)
            local cell = trim(step.cell)
            local pad = trim(step.pad)
            if map == "" then stepError(pc, kind, "map is required") end
            if cell == "" then cell = "Enter" end
            if pad == "" then pad = "Spawn" end
            bot.travel(map, cell, pad)
            pc = pc + 1
        elseif kind == "move" then
            local cell = trim(step.cell)
            local pad = trim(step.pad)
            if cell == "" then stepError(pc, kind, "cell is required") end
            if pad == "" then pad = "Spawn" end
            if not bot.move(cell, pad) then
                stepError(pc, kind, "could not move to " .. cell)
            end
            pc = pc + 1
        elseif kind == "kill" then
            local cell = trim(step.cell)
            if cell ~= "" and trim(bot.cell()):lower() ~= cell:lower() then
                bot.move(cell, "Spawn")
            end
            local monster = trim(step.monster)
            if monster == "" then monster = "*" end
            local times = math.max(1, math.floor(asNumber(step.times, 1)))
            for _ = 1, times do
                local ok, reason = bot.kill(monster)
                if not ok then
                    stepError(pc, kind, reason or ("kill failed for " .. monster))
                end
            end
            pc = pc + 1
        elseif kind == "hunt" then
            runHunt(step, pc, nil)
            pc = pc + 1
        elseif kind == "quest_accept" then
            local id = asNumber(step.id, 0)
            if id <= 0 then stepError(pc, kind, "quest id is required") end
            local q = bot.quest(id)
            local known, err = q.ensureKnown()
            if not known then stepError(pc, kind, err or ("quest " .. id .. " did not load")) end
            if not q.isAccepted() then
                local ok, acceptErr = q.accept()
                if not ok then stepError(pc, kind, acceptErr or ("could not accept quest " .. id)) end
            end
            pc = pc + 1
        elseif kind == "quest_turnin" then
            local id = asNumber(step.id, 0)
            if id <= 0 then stepError(pc, kind, "quest id is required") end
            local times = math.max(1, math.floor(asNumber(step.times, 1)))
            local q = bot.quest(id)
            local known, err = q.ensureKnown()
            if not known then stepError(pc, kind, err or ("quest " .. id .. " did not load")) end
            Shared.registerRewards(q)
            local choice = resolveChoice(q, step.choice)
            local ok, turnErr = q.turnIn(choice, times)
            if not ok then stepError(pc, kind, turnErr or ("turn-in failed for quest " .. id)) end
            pc = pc + 1
        elseif kind == "quest_loop" then
            local id = asNumber(step.id, 0)
            if id <= 0 then stepError(pc, kind, "quest id is required") end
            local times = math.floor(asNumber(step.times, 1))
            local q = bot.quest(id)
            local known, err = q.ensureKnown()
            if not known then stepError(pc, kind, err or ("quest " .. id .. " did not load")) end
            Shared.registerRewards(q)
            local done = 0
            while times <= 0 or done < times do
                if not q.isAccepted() then
                    local ok, acceptErr = q.accept()
                    if not ok then stepError(pc, kind, acceptErr or ("could not accept quest " .. id)) end
                end
                runHunt(step, pc, q)
                local choice = resolveChoice(q, step.choice)
                local ok, turnErr = q.turnIn(choice, 1)
                if not ok then stepError(pc, kind, turnErr or ("turn-in failed for quest " .. id)) end
                done = done + 1
                log("quest " .. id .. " turned in (" .. done .. (times > 0 and ("/" .. times) or "") .. ")")
            end
            pc = pc + 1
        elseif kind == "drops_add" then
            local list = normalizeDrops(step.items)
            if #list > 0 then bot.drop.register(list) end
            pc = pc + 1
        elseif kind == "buy" then
            local shopId = asNumber(step.shop, 0)
            local map = trim(step.map)
            local item = trim(step.item)
            local qty = math.max(1, math.floor(asNumber(step.qty, 1)))
            if shopId <= 0 then stepError(pc, kind, "shop id is required") end
            if map == "" then stepError(pc, kind, "map is required") end
            if item == "" then stepError(pc, kind, "item is required") end
            local opts = asBool(step.coins, false) and { coins = true } or nil
            local ok, err = bot.shop(shopId, map):buy(item, qty, opts)
            if not ok then stepError(pc, kind, err or ("buy failed for " .. item)) end
            pc = pc + 1
        elseif kind == "bank_withdraw" then
            local item = trim(step.item)
            if item == "" then stepError(pc, kind, "item is required") end
            bot.inventory.ensureBank()
            local ok, err = bot.inventory.bankWithdraw(item)
            if not ok then stepError(pc, kind, err or ("withdraw failed for " .. item)) end
            pc = pc + 1
        elseif kind == "bank_deposit" then
            local item = trim(step.item)
            if item == "" then stepError(pc, kind, "item is required") end
            bot.inventory.ensureBank()
            local ok, err = bot.inventory.bankDeposit(item)
            if not ok then stepError(pc, kind, err or ("deposit failed for " .. item)) end
            pc = pc + 1
        elseif kind == "equip" then
            local item = trim(step.item)
            if item == "" then stepError(pc, kind, "item is required") end
            bot.inventory.ensureBank()
            if bot.inventory.count(item) <= 0 and bot.inventory.count(item, "bank") > 0 then
                bot.inventory.bankWithdraw(item)
            end
            local ok, err = bot.inventory.equip(item)
            if not ok then stepError(pc, kind, err or ("equip failed for " .. item)) end
            pc = pc + 1
        elseif kind == "goto" then
            if evalCondition(step.when, pc) then
                local target = trim(step.label)
                local now = engine.now()
                local entry = jumpCounts[target]
                if not entry or (now - entry.since) > FAST_JUMP_WINDOW_MS then
                    jumpCounts[target] = { since = now, count = 1 }
                else
                    entry.count = entry.count + 1
                    if entry.count > MAX_FAST_JUMPS then
                        stepError(pc, kind, "tight loop jumping to \"" .. target .. "\"")
                    end
                end
                engine.wait(JUMP_PAUSE_MS)
                pc = labels[target]
            else
                pc = pc + 1
            end
        elseif kind == "wait" then
            local ms = math.max(0, asNumber(step.ms, 500))
            engine.wait(ms)
            pc = pc + 1
        elseif kind == "log" then
            log(trim(step.message))
            pc = pc + 1
        elseif kind == "stop" then
            local reason = trim(step.reason)
            log(reason ~= "" and ("stopped: " .. reason) or "stopped")
            return true
        else
            stepError(pc, kind, "unsupported step type")
        end

        if loop and pc > #steps and #steps > 0 then
            pc = 1
        end
    end

    log("finished " .. name)
    return true
end

return M
