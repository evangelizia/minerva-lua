-- Party quest help for quest 4 (Hideous Tail): every required account
-- accepts the quest, fights Zardman Grunt in forest Forest3, and turns in
-- five Hideous Zard Tails. An account that already completed the quest stays
-- in the phase as a helper.

local QUEST = 4
local ITEM = "Hideous Zard Tail"
local QTY = 5
local MONSTER = "Zardman Grunt"
local registered = false

local function bag_count()
    local count = 0
    for _, item in pairs(engine.inventory.items) do
        if item.name and item.name:lower() == ITEM:lower() then
            count = count + (item.qty or 0)
        end
    end
    return count
end

local function step()
    local q = bot.quest(QUEST)
    local known, err = q.ensureKnown()
    if not known then error("quest " .. QUEST .. " did not load: " .. tostring(err)) end
    if q.status() == "completed" then return "done" end
    if not q.isAccepted() then
        local ok, reason = q.accept()
        if not ok then error("quest " .. QUEST .. " accept failed: " .. tostring(reason)) end
    end
    if not registered then
        bot.drop.add(ITEM)
        registered = true
    end
    if bag_count() >= QTY then
        local ok, reason = q.turnIn()
        if not ok then error("quest " .. QUEST .. " turn-in failed: " .. tostring(reason)) end
        return "done"
    end
    return "working"
end

-- One bounded fight pass; prepare calls this again while any member is still
-- working so it can also poll their results between passes.
local function work()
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
