--- name: Ghost Nexus
--- keywords: story, shadows of war, ghost nexus, akio, mahou

-- Ghost Nexus, ported from CoreSoW.GhostNexus.
-- Quests 7106-7118 find Akio's parents, drive back the infernal
-- knights and face Mahou's Anguish in the Ghost Nexus.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("GhostNexus: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("GhostNexus: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("GhostNexus: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("GhostNexus: " .. tostring(err), 0) end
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
            error("GhostNexus: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("GhostNexus: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(7118) then
        print("GhostNexus: already complete")
        return
    end

    mapItemQuest(7106, "ghostnexus", { 6700 })
    killQuest(7107, "ghostnexus", {
        { monster = "Chaos Goat", item = "Chaos Creature Slain", qty = 10 },
    })
    killQuest(7108, "ghostnexus", {
        { monster = "Chaos Sp-eye", item = "Chaos Sp-Eye Slain", qty = 8 },
    })
    mapItemQuest(7109, "ghostnexus", { 6701 })
    killQuest(7110, "ghostnexus", {
        { monster = "Chaos Goat", item = "Goat Milk", qty = 5 },
        { monster = "Chaos Wolf", item = "Wolf Meat", qty = 5 },
    })
    killQuest(7111, "ghostnexus", {
        { monster = "Gnarltooth", item = "Gnarltooth Slain", qty = 1 },
    })
    killQuest(7112, "ghostnexus", {
        { monster = "Infernal Knight", item = "Infernal Knight Slain", qty = 10 },
    })
    killQuest(7113, "ghostnexus", {
        { monster = "Abumi Guchi", item = "Yokai Subdued", qty = 8 },
    })
    killQuest(7114, "ghostnexus", {
        { monster = "Infernal Knight", item = "Spare Weapon", qty = 8 },
        { monster = "Abumi Guchi", item = "Crate of Food", qty = 8 },
    })
    killQuest(7115, "ghostnexus", {
        { monster = "Nether Warlock", item = "Nether Warlock Slain", qty = 1 },
    })
    killQuest(7116, "ghostnexus", {
        { monster = "Manifestation of Grief", item = "Grief Soothed", qty = 10 },
    })
    killQuest(7117, "ghostnexus", {
        { monster = "Manifestation of Rage", item = "Rage Released", qty = 10 },
    })
    killQuest(7118, "ghostnexus", {
        { monster = "Mahou's Anguish", item = "Mahou's Anguish Faced", qty = 1 },
    })
    print("GhostNexus: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
