--- name: Dark War Legion
--- keywords: story, legion, nation, dark war, dagerecruit, dirtlicker

-- Dark War Legion, ported from DarkWarLegionandNation.DarkWarLegion.
-- Quests 8556-8588 recruit for the Legion in Dagerecruit,
-- then fight the Dark War in the Legion warzone.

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
        error("DarkWarLegion: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DarkWarLegion: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DarkWarLegion: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("DarkWarLegion: " .. tostring(err), 0) end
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
            error("DarkWarLegion: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DarkWarLegion: quest " .. id .. " " .. tostring(err), 0)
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
            error("DarkWarLegion: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(8588) then
        print("DarkWarLegion: already complete")
        return
    end

    killQuest(8556, "dagerecruit", {
        { monster = "Dark Makai", item = "Dark Makai Defeated", qty = 8 },
    })
    mapItemQuest(8557, "dagerecruit", { 9883 }, {
        { cell = "Enter", pad = "Spawn", monster = "Dreadfiend",
          item = "Fiend Energy Collected", qty = 4 },
    })
    killQuest(8558, "dagerecruit", {
        { cell = "Enter", pad = "Spawn", monster = "Dreadfiend",
          item = "Dreadfiend Defeated", qty = 6 },
    })
    mapItemQuest(8559, "dagerecruit", { 9884 })
    killQuest(8560, "dagerecruit", {
        { cell = "r3", pad = "Left", monster = "Graython",
          item = "Graython Defeated", qty = 1 },
    })
    mapItemQuest(8561, "dagerecruit", { 9885 }, {
        { monster = "Scared Wildcat", item = "Wildlife Cleared", qty = 10 },
    })
    killQuest(8562, "dagerecruit", {
        { cell = "Enter", pad = "Spawn", monster = "Dreadfiend",
          item = "Void Crystals", qty = 3 },
    })
    killQuest(8563, "dagerecruit", {
        { monster = "Scared Wildcat", item = "Death Charge", qty = 10 },
    })
    mapItemQuest(8564, "dagerecruit", { 9886 })
    killQuest(8565, "dagerecruit", {
        { monster = "Nuckelavee", item = "Nuckelavee Defeated", qty = 1 },
    })
    killQuest(8566, "dagerecruit", {
        { monster = "Bloodfiend", item = "Bloodfiends Defeated", qty = 6 },
    })
    killQuest(8567, "dagerecruit", {
        { monster = "Bloodfiend", item = "Unstable Void Energy", qty = 4 },
    })
    mapItemQuest(8568, "dagerecruit", { 9887 })
    killQuest(8569, "dagerecruit", {
        { monster = "Infernal Fiend", item = "Infernal Fiend Defeated", qty = 10 },
    })
    killQuest(8570, "dagerecruit", {
        { monster = "Smaras", item = "Smaras Defeated", qty = 1 },
    })
    killQuest(8571, "dagerecruit", {
        { monster = "Funa-yurei", item = "Funa-Yurei Defeated", qty = 10 },
    })
    mapItemQuest(8572, "dagerecruit", { 9888 }, {
        { monster = "Funa-yurei", item = "Yokai Energy", qty = 4 },
    })
    killQuest(8573, "dagerecruit", {
        { monster = "Shadow Clone", item = "Shadow Defeated", qty = 6 },
    })
    killQuest(8574, "dagerecruit", {
        { monster = "Shadow Clone", item = "Defenses Cleared", qty = 15 },
    })
    killQuest(8575, "dagerecruit", {
        { monster = "Hebimaru", item = "Hebimaru Defeated", qty = 1 },
    })
    killQuest(8576, "dagerecruit", {
        { cell = "Enter", pad = "Spawn", monster = "Dreadfiend",
          item = "Dreadfiend Defeated", qty = 6 },
        { monster = "Dark Makai", item = "Dark Makai Defeated", qty = 6 },
        { monster = "Bloodfiend", item = "Bloodfiend Defeated", qty = 6 },
        { monster = "Infernal Fiend", item = "Infernal Fiend Defeated", qty = 6 },
    })
    killQuest(8584, "darkwarlegion", {
        { monster = "Dreadfiend", item = "Nation Badge", qty = 5 },
    })
    killQuest(8586, "darkwarlegion", {
        { monster = "Dreadfiend", item = "Nation's Dread", qty = 5 },
    })
    killQuest(8587, "darkwarlegion", {
        { monster = "Manslayer Fiend", item = "ManSlayer Slain", qty = 5 },
    })
    killQuest(8588, "darkwarlegion", {
        { monster = "Dirtlicker", item = "Dirtlicker Defeated", qty = 1 },
    })
    print("DarkWarLegion: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
