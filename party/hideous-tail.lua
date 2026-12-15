-- Party quest help for quest 4 (Hideous Tail): every required account
-- accepts the quest, fights Zardman Grunt in forest Forest3, and turns in
-- five Hideous Zard Tails. An account that already completed the quest stays
-- in the phase as a helper.

local QUEST = 4
local ITEM_ID = 32
local ITEM = "Hideous Zard Tail"
local QTY = 5
local MONSTER = "Zardman Grunt"
local registered = false

local function bag_count()
    local count = 0
    for _, item in pairs(engine.inventory.items) do
        if item.item_id == ITEM_ID
            or (item.name and item.name:lower() == ITEM:lower()) then
            count = count + (item.qty or 0)
        end
    end
    return count
end

local function floor_count()
    local count = 0
    for _, item in ipairs(engine.drops()) do
        if item.item_id == ITEM_ID
            or (item.name and item.name:lower() == ITEM:lower()) then
            count = count + (item.qty or 1)
        end
    end
    return count
end

local function report(ctx, status, count)
    if not ctx or not ctx.account then return end
    engine.shared.set("quest:hideous-tail:" .. ctx.account:lower(), {
        version = 2,
        status = status,
        count = count,
        floor = floor_count(),
        target = engine.player.target,
        loaded = engine.inventory.loaded,
        at = engine.now(),
    })
end

local function step(ctx)
    local q = bot.quest(QUEST)
    local known, err = q.ensureKnown()
    if not known then error("quest " .. QUEST .. " did not load: " .. tostring(err)) end
    if q.status() == "completed" then
        report(ctx, "completed", bag_count())
        return "done"
    end
    if not q.isAccepted() then
        local ok, reason = q.accept()
        if not ok then error("quest " .. QUEST .. " accept failed: " .. tostring(reason)) end
    end
    if not registered then
        bot.drop.add({ ITEM_ID, ITEM })
        registered = true
    end
    local count = bag_count()
    report(ctx, q.status(), count)
    if count >= QTY then
        local ok, reason = q.turnIn()
        if not ok then error("quest " .. QUEST .. " turn-in failed: " .. tostring(reason)) end
        report(ctx, "completed", bag_count())
        return "done"
    end
    return "working"
end

-- One bounded fight pass; prepare calls this again while any member is still
-- working so it can also poll their results between passes.
local last_progress, last_progress_at

local function progress(ctx)
    local spec = engine.shared.get("party:phase")
    if type(spec) ~= "table" or type(spec.members) ~= "table" then return end
    local parts = {}
    for _, member in ipairs(spec.members) do
        if tostring(member):lower() ~= ctx.account:lower() then
            local row = engine.shared.get("quest:hideous-tail:" .. tostring(member):lower())
            if type(row) == "table" then
                local age = math.floor((engine.now() - (row.at or engine.now())) / 1000)
                parts[#parts + 1] = tostring(member) .. " " .. tostring(row.count or 0) .. "/" .. QTY
                    .. " floor=" .. tostring(row.floor or 0)
                    .. " target=" .. tostring(row.target)
                    .. " " .. tostring(row.status)
                    .. " loaded=" .. tostring(row.loaded)
                    .. " age=" .. age .. "s"
            else
                parts[#parts + 1] = tostring(member) .. " no update"
            end
        end
    end
    if #parts == 0 then return end
    local line = "quest progress: " .. table.concat(parts, "; ")
    local now = engine.now()
    if line ~= last_progress or now - (last_progress_at or -math.huge) >= 10000 then
        last_progress, last_progress_at = line, now
        engine.log(line)
    end
end

local function work(ctx)
    progress(ctx)
    local monster = bot.monster(MONSTER)
    if not monster then return end
    bot.combat.kill(monster, { timeout = 1000 })
end

return {
    map = "forest",
    cell = "Forest3",
    pad = "Left",
    quest = QUEST,
    monster = MONSTER,
    item = ITEM,
    qty = QTY,
    step = step,
    work = work,
}
