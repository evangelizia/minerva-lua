--- name: Temple Siege
--- keywords: story, temple delve, temple siege, templesiege, nulgath, seasonal, birthday

-- Temple Siege, ported from TempleSiege.CompleteTempleSiege.
-- Quests 9058-9067 in templesiege. The seasonal map only exists
-- while the event runs; a failed join there is the inactive
-- signal, and the chapter returns quietly. Blind Devotion
-- (9060) hunts by item id because its two drops share a name.
-- Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "TempleSiege"
local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function nameKey(text)
    return tostring(text or ""):gsub("%s+", " "):match("^%s*(.-)%s*$"):lower()
end

-- The seasonal maps only exist while the event runs; a failed
-- join there is the inactive signal.
local function seasonalActive(map)
    local ok = pcall(bot.travel, map)
    if not ok then return false end
    return bot.player.map ~= nil and nameKey(bot.player.map) == nameKey(map)
end

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error(LABEL .. ": quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error(LABEL .. ": turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error(LABEL .. ": quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
end

-- A single-monster kill quest: the drop comes from the quest's turn-in
-- definition instead of a hardcoded item name.
local function killQuest(id, map, monster)
    local quest = bot.quest(id)
    local known, why = quest.ensureKnown()
    if not known then
        error(LABEL .. ": quest " .. id .. " did not load: " .. tostring(why), 0)
    end
    local data = quest.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        error(LABEL .. ": quest " .. id .. " has no turn-in requirements", 0)
    end
    local steps = {}
    for _, need in ipairs(needs) do
        steps[#steps + 1] = {
            monster = monster,
            item = need.item,
            qty = need.qty or 1,
        }
    end
    completeQuest(id, map, steps)
end

local function huntQuest(id, map, steps)
    completeQuest(id, map, steps)
end

-- Send the room's map items until the accepted quest has every turn-in item;
-- map rooms hand out several quest items or changed counts. Hunts run first.
local function collectForQuest(q, map, sends)
    local arrived, joinErr = bot.travel(map)
    if arrived == false then
        return false, "could not join " .. tostring(map) .. ": " .. tostring(joinErr)
    end
    if bot.player.map == nil
        or tostring(bot.player.map):lower() ~= tostring(map):lower() then
        return false, "could not join " .. tostring(map)
    end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= MAP_ITEM_TIMEOUT then
            return false, "map items did not arrive in " .. tostring(map)
        end
        local problem = q.turnInProblem()
        for _, send in ipairs(sends) do
            if q.isReady() then return true end
            engine.send("getMapItem", send)
            bot.wait(MAP_ITEM_PACE)
            if q.isReady() or q.turnInProblem() ~= problem then break end
        end
    end
    return true
end

local function mapItemQuest(id, map, sends, hunts)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, need in ipairs(hunts or {}) do
        local ok, err = Shared.huntItem(map, need, { quest = q })
        if not ok then
            error(LABEL .. ": quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error(LABEL .. ": quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

-- Blind Devotion (9060): two drops share one item name, so Skua
-- hunts item ids 75700 (off Overdriven Paladin) and 75701 (off
-- Light Elemental), five each.
local function blindDevotion()
    if completedBefore(9060) then return end
    local q = accept(9060)
    if not q then return end
    local ok, err = Shared.huntMonster("templesiege", "Overdriven Paladin",
        75700, 5, { timeout = false, quest = q })
    if not ok then
        error(LABEL .. ": quest 9060 hunt 75700 failed: " .. tostring(err), 0)
    end
    ok, err = Shared.huntMonster("templesiege", "Light Elemental",
        75701, 5, { timeout = false, quest = q })
    if not ok then
        error(LABEL .. ": quest 9060 hunt 75701 failed: " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(9067) then
        print(LABEL .. ": already complete")
        return true
    end

    if not seasonalActive("templesiege") then
        print(LABEL .. ": seasonal event is not active")
        return true
    end

    mapItemQuest(9058, "templesiege", { 11129 }, {
        { monster = "Light Elemental", item = "Solidified Light", qty = 8 },
    })
    killQuest(9059, "templesiege", "Overdriven Paladin")
    blindDevotion()
    mapItemQuest(9061, "templesiege", { 11130, 11131, 11132 })
    huntQuest(9062, "templesiege", {
        { monster = "Overdriven Paladin", item = "Engraved Vambrace", qty = 3 },
        { monster = "Light Elemental", item = "Elemental Bracelet", qty = 3 },
    })
    mapItemQuest(9063, "templesiege", { 11133, 11134 })
    killQuest(9064, "templesiege", "Doomed Beast")
    killQuest(9065, "templesiege", "Doomed Troll")
    huntQuest(9066, "templesiege", {
        { monster = "Doomed Troll", item = "Troll Tusks", qty = 6 },
        { monster = "Doomed Beast", item = "Beast Eyes", qty = 6 },
    })
    killQuest(9067, "templesiege", "Doomed Oblivion")
    print(LABEL .. ": complete")
    return true
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
