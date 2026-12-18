--- name: Tower of Mirrors
--- keywords: story, throne of darkness, tower of mirrors, towerofmirrors, scarletta, groglurk

-- Tower of Mirrors, ported from CoreToD.TowerofMirrors.
-- Quests 5314-5332 climb the Tower of Mirrors and defeat
-- the Groglurk.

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
        error("TowerOfMirrors: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("TowerOfMirrors: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("TowerOfMirrors: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("TowerOfMirrors: " .. tostring(err), 0) end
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
            error("TowerOfMirrors: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("TowerOfMirrors: quest " .. id .. " " .. tostring(err), 0)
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
            error("TowerOfMirrors: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5332) then
        print("TowerOfMirrors: already complete")
        return
    end

    killQuest(5314, "towerofmirrors", {
        { monster = "Glassgoyle", item = "Glass Powder", qty = 8 },
        { monster = "Glass Serpent", item = "Reflective Venom", qty = 4 },
    })
    mapItemQuest(5315, "towerofmirrors", { 4691, 4692 }, {
        { monster = "Silver Elemental", item = "Mirror Key", qty = 1 },
    })
    killQuest(5316, "towerofmirrors", {
        { monster = "Phans", item = "Mosh Past the Phans", qty = 8 },
        { monster = "Phans", item = "Backstage Pass", qty = 1 },
    })
    killQuest(5317, "towerofmirrors", {
        { item = "Lathannos the Reversed Defeated", qty = 1 },
    })
    mapItemQuest(5318, "towerofmirrors", { 4687, 4693 }, {
        { monster = "Silver Elemental", item = "Andres' Mirror Key", qty = 1 },
    })
    killQuest(5319, "towerofmirrors", {
        { monster = "Runway Wraith", item = "Runway Wraith Defeated", qty = 6 },
        { monster = "Runway Wraith", item = "Avant-Garde Footwear", qty = 1 },
        { monster = "Runway Wraith", item = "Retro Wig", qty = 1 },
        { monster = "Runway Wraith",
          item = "Someone's Wearable Art Project", qty = 1 },
    })
    killQuest(5320, "towerofmirrors", {
        { item = "Lukrisio the Buffed Defeated", qty = 1 },
    })
    mapItemQuest(5321, "towerofmirrors", { 4688, 4694 }, {
        { monster = "Silver Elemental", item = "Gisele's Mirror Key", qty = 1 },
    })
    killQuest(5322, "towerofmirrors", {
        { monster = "Pageant Mom", item = "Pageant Mom Defeated", qty = 8 },
        { monster = "Pageant Mom", item = "Pageant Sash", qty = 1 },
    })
    killQuest(5323, "towerofmirrors", {
        { item = "Mendeskar the Smudged Defeated", qty = 1 },
    })
    mapItemQuest(5324, "towerofmirrors", { 4689, 4695 }, {
        { monster = "Silver Elemental", item = "Emilia's Mirror Key", qty = 1 },
    })
    killQuest(5325, "towerofmirrors", {
        { monster = "Stage Tech", item = "Stage Tech Defeated", qty = 9 },
        { monster = "Stage Tech", item = "Rope Ladder", qty = 1 },
    })
    killQuest(5326, "towerofmirrors", {
        { item = "Atticus the Warped Defeated", qty = 1 },
    })
    mapItemQuest(5327, "towerofmirrors", { 4690, 4696 }, {
        { monster = "Silver Elemental", item = "Dora's Mirror Key", qty = 1 },
    })
    killQuest(5328, "towerofmirrors", {
        { monster = "Sasquatch", item = "Sasquatches Defeated", qty = 10 },
        { monster = "Sasquatch", item = "Tracking Tag", qty = 5 },
    })
    killQuest(5329, "towerofmirrors", {
        { item = "Leofire the Shattered Defeated", qty = 1 },
    })
    killQuest(5330, "towerofmirrors", {
        { monster = "Fervent Suitor", item = "Token of Love", qty = 10 },
    })
    mapItemQuest(5331, "towerofmirrors", { 4697 })
    killQuest(5332, "towerofmirrors", {
        { item = "Defeat the Groglurk", qty = 1 },
    })
    print("TowerOfMirrors: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
