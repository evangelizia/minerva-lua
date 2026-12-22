--- name: Wrath
--- keywords: story, seven deadly dragons, wrath, gorgorath, dragonbone, dracolich

-- Wrath, ported from Core7DD.Wrath.
-- Quests 6110-6120 in wrath, then 6163-6170 in dragonbone,
-- slaying Gorgorath. The Final Ingredient (6113) needs the Holy
-- Wasabi from quest 1075 (Dried Wasabi Powder off Doomwood
-- Ectomancers, Blessed Water in lightguard), farmed first when
-- it is not held, as Skua does.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Wrath: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Wrath: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Wrath: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Wrath: " .. tostring(err), 0) end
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
        local ok, err = Shared.huntItem(map, need, { timeout = false })
        if not ok then
            error("Wrath: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Wrath: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function ensureHolyWasabi()
    if bot.inventory.owns("Holy Wasabi") then return true end
    bot.drop.add("Holy Wasabi")
    -- The turn-in can complete without the reward entering the bag (a full
    -- bag keeps it out, and the quest runner reads that as success), so
    -- check ownership after the run and take one more cycle before giving
    -- up: re-turning 1075 in grants Holy Wasabi again.
    for _ = 1, 2 do
        local ok, err = Class.runQuest(1075, {
            { map = "doomwood", monster = "Doomwood Ectomancer",
              item = "Dried Wasabi Powder", qty = 4 },
            { map = "lightguard", collect = {
                { send = 428, item = "Blessed Water", qty = 1 },
            } },
        }, { waitChain = false, register_rewards = true })
        if not ok then return false, err end
        if bot.inventory.owns("Holy Wasabi") then return true end
        bot.drop.pickup({ "Holy Wasabi" })
        if Shared.waitFor("Holy Wasabi", 1, { timeout = 5000 }) then return true end
    end
    return false, "Holy Wasabi did not arrive after quest 1075"
        .. " (free a bag slot and rerun if the bag is full)"
end

local function run()
    if completedBefore(6170) then
        print("Wrath: already complete")
        return
    end

    killQuest(6110, "wrath", {
        { monster = "Fishbones", item = "Fishbones Slain", qty = 5 },
        { monster = "Bone Terror", item = "Bone Terror Slain", qty = 5 },
    })
    killQuest(6111, "wrath", {
        { monster = "Dark Fire", item = "Dark Fire Extinguished", qty = 8 },
    })
    mapItemQuest(6112, "wrath", { 5541 }, {
        { monster = "Bone Terror", item = "Bone Shrapnel", qty = 6 },
    })
    if not completedBefore(6113) then
        local ok, err = ensureHolyWasabi()
        if not ok then
            error("Wrath: Holy Wasabi: " .. tostring(err), 0)
        end
        completeQuest(6113, "wrath", {})
    end
    mapItemQuest(6114, "wrath", { 5542 })
    mapItemQuest(6115, "wrath", { 5540 })
    mapItemQuest(6116, "wrath", { 5544 }, {
        { monster = "Undead Pirate", item = "Undead Pirates Slain", qty = 8 },
    })
    killQuest(6117, "wrath", {
        { monster = "Mutineer", item = "Mutineers Slain", qty = 8 },
        { monster = "Mutineer", item = "Cargo Hold Key", qty = 1 },
    })
    mapItemQuest(6118, "wrath", { 5545 })
    killQuest(6119, "wrath", {
        { monster = "Droghor", item = "Droghor the Screecher Defeated", qty = 1 },
    })
    killQuest(6120, "wrath", {
        { monster = "Gorgorath", item = "Gorgorath Defeated", qty = 1 },
    })
    mapItemQuest(6163, "dragonbone", { 5587 }, {
        { monster = "Bone Dragonling", item = "Bone Dragonlings Slain", qty = 5 },
        { monster = "Dark Fire", item = "Dark Fire Extinguished", qty = 5 },
    })
    killQuest(6164, "dragonbone", {
        { monster = "Bone Terror", item = "Scrap of Map", qty = 5 },
    })
    killQuest(6165, "dragonbone", {
        { monster = "Bone Wyvern", item = "Dracolich Heart", qty = 3 },
    })
    mapItemQuest(6166, "dragonbone", { 5588 })
    mapItemQuest(6167, "dragonbone", { 5589 })
    mapItemQuest(6168, "dragonbone", { 5590 })
    mapItemQuest(6169, "dragonbone", { 5591 }, {
        { monster = "DragonShade", item = "Key to the Lair", qty = 1 },
    })
    killQuest(6170, "dragonbone", {
        { monster = "Gorgorath", item = "Gorgorath Slain", qty = 1 },
    })
    print("Wrath: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
