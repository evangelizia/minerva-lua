--- name: Death Pit
--- keywords: story, throne of darkness, death pit, deathpit, pax, omar

-- Death Pit, ported from CoreToD.DeathPit.
-- Quests 5133-5154 mingle, then fight every round of the
-- Death Pit up to Warlord Pax.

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
        error("DeathPit: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("DeathPit: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("DeathPit: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("DeathPit: " .. tostring(err), 0) end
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
            error("DeathPit: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("DeathPit: quest " .. id .. " " .. tostring(err), 0)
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
            error("DeathPit: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5154) then
        print("DeathPit: already complete")
        return
    end

    mapItemQuest(5133, "deathpit",
        { 4484, 4485, 4486, 4487, 4488, 4489, 4490, 4491 })
    killQuest(5134, "deathpit", {
        { monster = "Training Dummy", item = "Training Dummy Battled", qty = 4 },
    })
    killQuest(5135, "deathpit", {
        { monster = "Omar the Meek", item = "Omar Defeated", qty = 1 },
    })
    killQuest(5136, "deathpit", {
        { monster = "Sneevil", item = "Sneevil Defeated", qty = 4 },
    })
    killQuest(5137, "deathpit", {
        { monster = "Hattori", item = "Hattori Defeated", qty = 1 },
    })
    killQuest(5138, "deathpit", {
        { monster = "Giant Green Slime", item = "Giant Slime Defeated", qty = 1 },
        { monster = "Slime", item = "Slime Defeated", qty = 4 },
    })
    killQuest(5139, "deathpit", {
        { monster = "Sludgelord", item = "Sludge Lord Defeated", qty = 1 },
    })
    killQuest(5140, "deathpit", {
        { monster = "Salamander", item = "Salamander Defeated", qty = 4 },
    })
    killQuest(5141, "deathpit", {
        { monster = "Trobble", item = "Fight the Trobble?", qty = 1 },
    })
    killQuest(5142, "deathpit", {
        { monster = "Trobble", item = "Fight the Trobble", qty = 1 },
    })
    killQuest(5143, "deathpit", {
        { monster = "Horc Gladiator", item = "Fight the Horcs!", qty = 8 },
    })
    killQuest(5144, "deathpit", {
        { monster = "Drakel Brawler", item = "Drakel Brawler Defeated", qty = 3 },
    })
    killQuest(5145, "deathpit", {
        { monster = "Drakel Gladiator", item = "Drakel Gladiator Defeated", qty = 4 },
    })
    killQuest(5146, "deathpit", {
        { monster = "Drakel Battlemaster", item = "Drakel Battlemaster Defeated", qty = 5 },
    })
    killQuest(5147, "deathpit", {
        { monster = "General Gall", item = "General Gall Defeated", qty = 1 },
    })
    killQuest(5148, "deathpit", {
        { monster = "Drakel Brawler", item = "Velm's Minions Defeated", qty = 5 },
    })
    killQuest(5149, "deathpit", {
        { monster = "General Velm", item = "General Velm Defeated", qty = 1 },
    })
    killQuest(5150, "deathpit", {
        { monster = "Drakel Battlemaster", item = "Chud's Minions Defeated", qty = 5 },
    })
    killQuest(5151, "deathpit", {
        { monster = "General Chud", item = "General Chud Defeated", qty = 1 },
    })
    killQuest(5152, "deathpit", {
        { monster = "Drakel Battlemaster", item = "Hun'Gar's Minions Defeated", qty = 5 },
    })
    killQuest(5153, "deathpit", {
        { monster = "General Hun'Gar", item = "General Hun'Gar Defeated", qty = 1 },
    })
    killQuest(5154, "deathpit", {
        { monster = "Warlord Pax", item = "Warlord Pax Defeated", qty = 1 },
    })
    print("DeathPit: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
