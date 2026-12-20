--- name: Temple Delve
--- keywords: story, temple delve, templedelve, temple siege, siegefortress, nulgath, seasonal, birthday, dage the evil

-- Temple Delve, ported from TempleDelve.Storyline. Quests
-- 9080-9089 in templedelve, then 9134-9143 in siegefortress
-- ending at Dage the Evil, after Temple Siege. The seasonal
-- maps only exist while the event runs; a failed join there is
-- the inactive signal, and the chapter returns quietly. Fights
-- with the equipped class; Skua's Solo swap for 9089 is not
-- ported, so bring a solo-capable class for Doomed Fiend and
-- Dage the Evil.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local TempleSiege = require("bots.story.temple-delve.01-temple-siege")

local LABEL = "TempleDelve"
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

local function run()
    if not seasonalActive("templedelve") then
        print(LABEL .. ": seasonal event is not active")
        return true
    end

    TempleSiege.main()

    killQuest(9080, "templedelve", "Overdriven Paladin")
    mapItemQuest(9081, "templedelve", { 11160, 11161 }, {
        { monster = "Doomed Troll", item = "Infested Troll Hide", qty = 7 },
    })
    mapItemQuest(9082, "templedelve", { 11162 }, {
        { monster = "Doomed Beast", item = "Beasts Freed", qty = 6 },
    })
    mapItemQuest(9083, "templedelve", { 11163 }, {
        { monster = "Delirious Elemental", item = "Fractured Light Shard", qty = 4 },
        { monster = "Infested Nation", item = "Nation Eliminated", qty = 4 },
    })
    killQuest(9084, "templedelve", "Infested Nation")
    killQuest(9085, "templedelve", "Delirious Elemental")
    mapItemQuest(9086, "templedelve", { 11164, 11165 })
    mapItemQuest(9087, "templedelve", { 11166, 11167 }, {
        { monster = "Delirious Elemental", item = "Elemental Vanquished", qty = 6 },
    })
    huntQuest(9088, "templedelve", {
        { monster = "Delirious Elemental", item = "Frenzied Essence", qty = 6 },
        { monster = "Infested Nation", item = "Nation Essence", qty = 6 },
    })
    killQuest(9089, "templedelve", "Doomed Fiend")
    killQuest(9134, "siegefortress", "Legion Dreadmarch")
    killQuest(9135, "siegefortress", "Legion Dread Knight")
    mapItemQuest(9136, "siegefortress", { 11312, 11313 })
    huntQuest(9137, "siegefortress", {
        { monster = "Legion Dread Knight", item = "Knight Demolished", qty = 6 },
        { monster = "Legion Dreadmarch", item = "Dreadmarch Demolished", qty = 6 },
    })
    killQuest(9138, "siegefortress", "Shadow Traitor")
    mapItemQuest(9139, "siegefortress", { 11314 }, {
        { monster = "Shadow Traitor", item = "Traitor Subdued", qty = 6 },
    })
    mapItemQuest(9140, "siegefortress", { 11315 }, {
        { monster = "Enslaved Elemental", item = "Light Rune", qty = 8 },
    })
    mapItemQuest(9141, "siegefortress", { 11316 }, {
        { monster = "Shadow Traitor", item = "Traitor Interrogated", qty = 5 },
        { monster = "Enslaved Elemental", item = "Light Strangled", qty = 5 },
    })
    killQuest(9142, "siegefortress", "Enslaved Astero")
    killQuest(9143, "siegefortress", "Dage the Evil")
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
