-- Party quest help for a kill-and-collect quest. ctx.args carries the quest
-- id, the map and cell holding the monsters, and one objective per turn-in
-- drop:
--
--   { quest = 27, map = "forest", cell = "Forest3", pad = "Left",
--     objectives = {
--       { monster = "Zardman Grunt", item_id = 32, item = "Hideous Zard Tail", qty = 5 },
--       { monster = "Boss Zardman", item_id = 35, item = "Chieftain's Head", qty = 1 },
--     } }
--
-- Every required account accepts the quest, picks up the listed drops, and
-- turns in once every objective is full. Accounts that already finished the
-- quest stay in the phase as helpers.

local registered = {}
local rotation = 0

local function same_name(a, b)
    return a ~= nil and b ~= nil and a:lower() == b:lower()
end

local function options(ctx)
    local args = ctx.args or {}
    assert(type(args.quest) == "number", "quest phase needs a quest id")
    assert(type(args.map) == "string" and args.map ~= "", "quest phase needs a map")
    assert(type(args.objectives) == "table" and #args.objectives > 0,
        "quest phase needs objectives")
    for _, objective in ipairs(args.objectives) do
        assert(type(objective.monster) == "string" and objective.monster ~= "",
            "quest objective needs a monster")
        assert(type(objective.qty) == "number" and objective.qty > 0,
            "quest objective needs a quantity")
        assert(type(objective.item_id) == "number" or type(objective.item) == "string",
            "quest objective needs an item id or name")
    end
    return args
end

local function matches(item, objective)
    return (objective.item_id ~= nil and item.item_id == objective.item_id)
        or (objective.item ~= nil and item.name
            and item.name:lower() == objective.item:lower())
end

local function bag_count(objective)
    local count = 0
    for _, item in pairs(engine.inventory.items) do
        if matches(item, objective) then count = count + (item.qty or 0) end
    end
    return count
end

local function label(objective)
    return objective.item or tostring(objective.item_id) or objective.monster
end

local function progress_text(args)
    local parts = {}
    for _, objective in ipairs(args.objectives) do
        local have = math.min(bag_count(objective), objective.qty)
        parts[#parts + 1] = label(objective) .. " " .. have .. "/" .. objective.qty
    end
    return table.concat(parts, ", ")
end

local function report(ctx, value)
    if ctx.report then ctx.report(value) end
end

local function step(ctx)
    local args = options(ctx)
    local q = bot.quest(args.quest)
    local known, err = q.ensureKnown()
    if not known then error("quest " .. args.quest .. " did not load: " .. tostring(err)) end
    if q.status() == "completed" then
        report(ctx, "completed")
        return "done"
    end
    if not q.isAccepted() then
        local ok, reason = q.accept()
        if not ok then error("quest " .. args.quest .. " accept failed: " .. tostring(reason)) end
    end
    local key = ctx.id or args.quest
    if not registered[key] then
        for _, objective in ipairs(args.objectives) do
            local drop = {}
            if objective.item_id ~= nil then drop[#drop + 1] = objective.item_id end
            if objective.item ~= nil then drop[#drop + 1] = objective.item end
            bot.drop.add(drop)
        end
        registered[key] = true
    end
    report(ctx, progress_text(args))
    for _, objective in ipairs(args.objectives) do
        if bag_count(objective) < objective.qty then return "working" end
    end
    local ok, reason = q.turnIn(args.choice)
    if not ok then error("quest " .. args.quest .. " turn-in failed: " .. tostring(reason)) end
    report(ctx, "completed")
    return "done"
end

local function work(ctx)
    local args = options(ctx)
    if not same_name(engine.player.map, args.map)
        or (args.cell ~= nil and not same_name(engine.player.cell, args.cell)) then
        bot.travel(args.map, args.cell, args.pad)
        return
    end
    local total = #args.objectives
    rotation = (rotation % total) + 1
    for offset = 0, total - 1 do
        local objective = args.objectives[((rotation - 1 + offset) % total) + 1]
        local monster = bot.monster(objective.monster)
        if monster then
            bot.combat.kill(monster, { timeout = 1000 })
            return
        end
    end
end

return {
    step = step,
    work = work,
}
