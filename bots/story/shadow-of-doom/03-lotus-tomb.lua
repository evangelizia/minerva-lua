--- name: Lotus Tomb
--- keywords: story, shadow of doom, lotus tomb, lotustomb, umbral, apophis

-- Lotus Tomb, ported from CoreShadowofDoom.LotusTomb.
-- Quests 9912-9920 (chain slot 525) in the Lotus Tomb, after
-- Camlan through its ReturnEarly stop (9442). Skua's
-- HuntMonsterQuest pairs map monsters to requirements in
-- order; the pairs are spelled out here. Fights with the
-- equipped class; Skua's Solo/Farm swaps are not ported.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Camlan = require("bots.story.shadow-of-doom.02-camlan")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("LotusTomb: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("LotusTomb: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("LotusTomb: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("LotusTomb: " .. tostring(err), 0) end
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
            error("LotusTomb: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("LotusTomb: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(9920) then
        print("LotusTomb: already complete")
        return
    end

    Camlan.main({ returnEarly = true })

    killQuest(9912, "lotustomb", {
        { monster = "Doomed Elf", item = "Corrupted Gold", qty = 3 },
    })
    mapItemQuest(9913, "lotustomb", { 13731 }, {
        { monster = "Umbral Armor", item = "Umbral Helmet", qty = 6 },
    })
    killQuest(9914, "lotustomb", {
        { monster = "Umbral Armor", item = "Umbral Steel", qty = 3 },
        { monster = "Doomed Elf", item = "Doomed Veins", qty = 1 },
    })
    killQuest(9915, "lotustomb", {
        { monster = "Umbral Serpent", item = "Violet Snake Skin", qty = 12 },
    })
    mapItemQuest(9916, "lotustomb", { 13732, 13733 })
    killQuest(9917, "lotustomb", {
        { monster = "Umbral Tomb Hound", item = "Hound's Tail", qty = 15 },
    })
    -- Blue Lotus x6 is clicked on screens 2-3 (map item 13735),
    -- not a hunt drop (wiki: Zhoom's Quests).
    mapItemQuest(9918, "lotustomb", { 13734, 13735 })
    killQuest(9919, "lotustomb", {
        { monster = "Umbral Serpent", item = "Chaorrupted Scale", qty = 6 },
        { monster = "Umbral Tomb Hound", item = "Chaorrupted Stone", qty = 9 },
    })
    killQuest(9920, "lotustomb", {
        { monster = "Apophis Chantress", item = "Apophis Chantress Defeated", qty = 1 },
    })
    print("LotusTomb: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
