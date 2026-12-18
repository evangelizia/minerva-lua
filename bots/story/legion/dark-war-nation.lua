--- name: Dark War Nation
--- keywords: story, legion, nation, dark war, darkwarnation, skew, dage

-- Dark War Nation, ported from DarkWarLegionandNation.DarkWarNation.
-- Quests 8578-8583 fight the Legion warzone for Skew and
-- defeat Dage the Evil. Requires Vath completed.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local POTION_SHOP = 2467
local POTION_NAME = "Bananach's Last Will"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("DarkWarNation: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DarkWarNation: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DarkWarNation: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("DarkWarNation: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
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
        local ok, err = Shared.huntItem(map, need)
        if not ok then
            error("DarkWarNation: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DarkWarNation: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




-- Chain quests whose item arrives on accept (offerings, arena tokens):
-- wait for readiness instead of turning in blind.
local function offeringQuest(id)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= 30000 then
            error("DarkWarNation: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(8583) then
        print("DarkWarNation: already complete")
        return
    end

    if not completedBefore(8580) then
        local q1 = accept(8578)
        local q2 = accept(8579)
        local ok, err = Shared.huntItem("darkwarnation", {
            cell = "Enter", pad = "Spawn", item = "Legion Badge", qty = 5,
        })
        if not ok then
            error("DarkWarNation: Legion Badge hunt failed: " .. tostring(err), 0)
        end
        local ok2, err2 = Shared.huntItem("darkwarnation", {
            cell = "Enter", pad = "Spawn", item = "Mega Legion Badge", qty = 3,
        })
        if not ok2 then
            error("DarkWarNation: Mega Legion Badge hunt failed: "
                .. tostring(err2), 0)
        end
        if q1 then turnIn(q1) end
        if q2 then turnIn(q2) end
    end
    killQuest(8580, "darkwarnation", {
        { monster = "Legion Doomknight", item = "Legion Doomed", qty = 5 },
    })
    killQuest(8581, "darkwarnation", {
        { monster = "Legion Dread Knight", item = "Legion's Dread", qty = 5 },
    })
    killQuest(8582, "darkwarnation", {
        { monster = "War", item = "War Defeated", qty = 1 },
    })
    killQuest(8583, "darkwarnation", {
        { monster = "Dage the Evil", item = "Dage Defeated", qty = 1 },
    })
    print("DarkWarNation: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
