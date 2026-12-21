--- name: StarSinc Story
--- keywords: story, starsinc, nova badge, supernova badge, star fragment, living star

-- StarSinc Story, ported from Story/StarSinc.cs. Quests
-- 4400-4410 and 4412 in starsinc (4411 is not in Skua's list),
-- run in order the way LegacyQuestManager does: each skips when
-- completed. Ends at the SuperNova Badge; 4413 (the Star
-- Fragment cycle Eternal Drakath uses) opens after it. Fights
-- with the equipped class; Skua's Farm/Solo swaps are not
-- ported, so bring a solo-capable class for Prime Dominus and
-- Final.
--
-- These quests are slotless and repeatable (once=false), so
-- the engine cannot tell a turned-in quest from an untouched
-- one after a restart: its completed status only comes from
-- live turn-in replies. Progress instead reads off the Nova
-- Badge chain itself -- each quest consumes the previous badge
-- and rewards the next -- so a rerun resumes at the quest whose
-- badge the bag, bank or house already holds, instead of
-- redoing the chain from 4400. Quest 4408 hunts its temp key
-- by item id (30591): the turn-in rewards a real item also
-- named Guard's Key (30631), and counting the hunt by name
-- would take that leftover reward for the temp key and skip
-- the farm.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "StarSinc"
local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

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

local function huntQuest(id, map, steps)
    completeQuest(id, map, steps)
end

-- Send the room's map items until the accepted quest has every turn-in item;
-- map rooms hand out several quest items or changed counts.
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

local function mapItemQuest(id, map, sends)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error(LABEL .. ": quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

-- The badge each quest rewards, in quest order; step i+1 is
-- the quest that consumes badge i.
local BADGES = {
    "Nova Badge 1.0", "Nova Badge 2.0", "Nova Badge 3.0",
    "Nova Badge 4.0", "Nova Badge 5.0", "Nova Badge 6.0",
    "Nova Badge 7.0", "Nova Badge 8.0", "Nova Badge 9.0",
    "Nova Badge 10.0", "Nova Badge 11.0",
}

local STEPS = {
    function()
        huntQuest(4400, "starsinc", {
            { monster = "Star Sprites", item = "Stardust", qty = 15 },
        })
    end,
    function()
        huntQuest(4401, "starsinc", {
            { monster = "Star Sprites", item = "Sprite Magic Essence", qty = 7 },
        })
    end,
    function() mapItemQuest(4402, "starsinc", { 3607 }) end,
    function() mapItemQuest(4403, "starsinc", { 3608 }) end,
    function()
        huntQuest(4404, "starsinc", {
            { monster = "Infernal Imp", item = "Darkness Fragment", qty = 5 },
            { monster = "Living Star", item = "Light Fragment", qty = 5 },
        })
    end,
    function()
        huntQuest(4405, "watchtower", {
            { cell = "Frame2", pad = "Left", monster = "Chaos Spider",
              item = "Chaos Fragment", qty = 10 },
        })
    end,
    function()
        huntQuest(4406, "starsinc", {
            { monster = "Star Sprites", item = "Monster Killed", qty = 15 },
        })
    end,
    function()
        huntQuest(4407, "starsinc", {
            { monster = "Fortress Guard", item = "Guard Slain", qty = 5 },
        })
    end,
    function()
        -- By item id, not name: see the header. 30591 is the
        -- temp key the turn-in consumes; 30631 is the real
        -- Guard's Key the turn-in rewards.
        huntQuest(4408, "starsinc", {
            { monster = "Fortress Guard", item = 30591, qty = 1 },
        })
    end,
    function()
        huntQuest(4409, "starsinc", {
            { monster = "Prime Dominus", item = "Prime Defeated", qty = 1 },
        })
    end,
    function() mapItemQuest(4410, "starsinc", { 3609 }) end,
    function()
        huntQuest(4412, "starsinc", {
            { cell = "r15", pad = "Left", monster = "Final",
              item = "Final Defeated", qty = 1 },
        })
    end,
}

-- The first step to run: just past the highest badge already
-- owned (drawn into the bag first, as the next quest's accept
-- and turn-in need it there), or the first quest with none.
local function resumeStep()
    for i = #BADGES, 1, -1 do
        if bot.inventory.owns(BADGES[i]) then
            Shared.withdrawBank(BADGES[i])
            return i + 1
        end
    end
    return 1
end

local function run()
    if bot.inventory.owns("SuperNova Badge") then
        print(LABEL .. ": already complete")
        return true
    end

    for i = resumeStep(), #STEPS do
        -- Fresh room before the beacon nodes (4410) and the
        -- Final fight (4412), as the whitemap resets did.
        if i == 11 or i == 12 then bot.travel("whitemap") end
        STEPS[i]()
        if i == 12 then bot.travel("whitemap") end
    end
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
