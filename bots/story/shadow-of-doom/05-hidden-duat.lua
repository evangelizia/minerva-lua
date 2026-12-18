--- name: Hidden Duat
--- keywords: story, shadow of doom, hidden duat, hiddenduat, isfet, neith

-- Hidden Duat, ported from CoreShadowofDoom.HiddenDuat.
-- Quests 9955-9964 (chain slot 576) in the Hidden Duat,
-- after Shadow Duat. Fights with the equipped class; Skua's
-- Solo swaps are not ported, so bring a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local ShadowDuat = require("bots.story.shadow-of-doom.04-shadow-duat")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("HiddenDuat: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("HiddenDuat: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("HiddenDuat: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("HiddenDuat: " .. tostring(err), 0) end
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
            error("HiddenDuat: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("HiddenDuat: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(9964) then
        print("HiddenDuat: already complete")
        return
    end

    ShadowDuat.main()

    mapItemQuest(9955, "hiddenduat", { 13812 }, {
        { monster = "Umbral Sphinx", item = "Sphinx's Tail", qty = 9 },
    })
    killQuest(9956, "hiddenduat", {
        { monster = "Umbral Royal Guard", item = "Royal Guard Amulet", qty = 9 },
    })
    mapItemQuest(9957, "hiddenduat", { 13813, 13814 })
    killQuest(9958, "hiddenduat", {
        { monster = "Umbral Sphinx", item = "Umbral Sphinx Resin", qty = 3 },
        { monster = "Umbral Royal Guard", item = "Guard's Stomach", qty = 3 },
    })
    mapItemQuest(9959, "hiddenduat", { 13815 }, {
        { monster = "Royal Mummy", item = "Royal Bandages", qty = 18 },
    })
    killQuest(9960, "hiddenduat", {
        { monster = "Anubian Overseer", item = "Anubian Mask", qty = 4 },
    })
    mapItemQuest(9961, "hiddenduat", { 13816, 13817 })
    mapItemQuest(9962, "hiddenduat", { 13818 }, {
        { monster = "Anubian Overseer", item = "Anubian Crest", qty = 3 },
        { monster = "Royal Mummy", item = "Mummy's Canopic Jar", qty = 12 },
    })
    killQuest(9963, "hiddenduat", {
        { monster = "Pharaoh Neith", item = "Neith Defeated", qty = 1 },
    })
    killQuest(9964, "hiddenduat", {
        { monster = "Umbral Chaos", item = "Umbral Chaos Defeated", qty = 1 },
    })
    print("HiddenDuat: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
