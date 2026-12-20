--- name: Feverfew
--- keywords: story, fire island, feverfew, parting the waters, tiger tiger burning bright

-- Feverfew, ported from CoreFireIsland.Feverfew. Quests
-- 4128-4142 in feverfew, after Pyrewatch. Quest 4138 needs
-- the abandon-and-reaccept reset Skua does before its hunts.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Pyrewatch = require("bots.story.fire-island.02-pyrewatch")

local LABEL = "Feverfew"
local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000
local AGGRO_TIMEOUT = 30000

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

-- Pyrewatch aggro follows the player into Feverfew; Skua waits
-- out its JumpWait loop before the first kill quest.
local function clearAggro(map)
    bot.travel(map)
    local started = engine.now()
    while engine.player.state == 2 do
        if engine.now() - started >= AGGRO_TIMEOUT then return end
        bot.wait(250)
    end
end

-- Skua abandons 4138 and reaccepts it before hunting (the client
-- abandon only clears local status, so the reaccept sends
-- acceptQuest again), then jumps to the Cut2 cutscene cell to
-- turn in.
local function partingTheWaters()
    if completedBefore(4138) then return end
    local q = accept(4138)
    if not q then return end
    engine.send("acceptQuest", 4138)
    bot.wait(1000)
    for _, need in ipairs({
        { monster = "Salamander", item = "Burning Ember", qty = 3 },
        { monster = "Coral Creeper", item = "Stoneskin Shard", qty = 3 },
        { monster = "Firestorm Knight", item = "Last Breath", qty = 3 },
        { monster = "Twisted Undine", item = "Undine's Tear", qty = 3 },
    }) do
        local ok, err = Shared.huntItem("feverfew", need, { quest = q })
        if not ok then
            error(LABEL .. ": quest 4138 hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    bot.travel("feverfew", "Cut2", "Left")
    turnIn(q)
end

local function run()
    if completedBefore(4142) then
        print(LABEL .. ": already complete")
        return true
    end

    Pyrewatch.main()

    clearAggro("feverfew")

    killQuest(4128, "feverfew", "Firestorm Knight")
    killQuest(4129, "feverfew", "Locked Chest")
    mapItemQuest(4130, "feverfew", { 3246, 3247 }, {
        { monster = "Coral Creeper", item = "Statue Torso", qty = 1 },
        { monster = "Twisted Undine", item = "Statue Base", qty = 1 },
        { monster = "Salamander", item = "Statue Core", qty = 1 },
        { monster = "Firestorm Knight", item = "Statue Plaque", qty = 1 },
    })
    mapItemQuest(4131, "feverfew", { 3245 }, {
        { monster = "Firestorm Knight", item = "Intent Rumor", qty = 3 },
        { monster = "Firestorm Major", item = "Location Rumor", qty = 2 },
        { monster = "Firestorm Knight", item = "Fate Rumor", qty = 2 },
        { monster = "Firestorm Major", item = "Identity Rumor", qty = 1 },
    })
    mapItemQuest(4132, "feverfew", { 3244 })
    mapItemQuest(4133, "feverfew", { 3243 }, {
        { monster = "Twisted Undine", item = "Locatrix Animus Found", qty = 1 },
    })
    huntQuest(4134, "feverfew", {
        { monster = "Salamander", item = "Salamander Tongue", qty = 3 },
        { monster = "Feverfew Vase", item = "Adderoot Powder", qty = 2 },
        { monster = "Twisted Undine", item = "Shadowbane Brine", qty = 4 },
        { monster = "Coral Creeper", item = "Charred Claw", qty = 3 },
        { monster = "Firestorm Knight", item = "Whispered Regret", qty = 1 },
    })
    mapItemQuest(4135, "feverfew", { 3248 })
    killQuest(4136, "feverfew", "Blazebinder")
    mapItemQuest(4137, "feverfew", { 3242 })
    partingTheWaters()
    huntQuest(4139, "feverfew", {
        { monster = "Feverfew Vase", item = "Saltwater Powder", qty = 3 },
        { monster = "Twisted Undine", item = "Undine Effluvia", qty = 2 },
        { monster = "Locked Chest", item = "Herbalist Manual", qty = 1 },
    })
    huntQuest(4140, "feverfew", {
        { monster = "Coral Creeper", item = "Coral Creeper Slain", qty = 3 },
        { monster = "Twisted Undine", item = "Twisted Undine Slain", qty = 3 },
        { monster = "Salamander", item = "Salamander Slain", qty = 3 },
    })
    mapItemQuest(4141, "feverfew", { 3241 })
    killQuest(4142, "feverfew", "Major Thermas")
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
