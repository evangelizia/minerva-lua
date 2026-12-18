--- name: ManaCradle
--- keywords: story, shadows of war, mana cradle, manacradle, malgor, mainyu

-- ManaCradle, ported from CoreSoW.ManaCradle.
-- Quests 9116-9125 gather mana in the Cradle and face
-- Malgor and The Mainyu.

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
        error("ManaCradle: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ManaCradle: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ManaCradle: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ManaCradle: " .. tostring(err), 0) end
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
            error("ManaCradle: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ManaCradle: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(9126) then
        print("ManaCradle: already complete")
        return
    end

    killQuest(9116, "manacradle", {
        { monster = "Elemental Attempt", item = "Elemental Droplets", qty = 12 },
    })
    killQuest(9117, "manacradle", {
        { monster = "Crystalized Mana", item = "Crystal Shard", qty = 14 },
    })
    mapItemQuest(9118, "manacradle", { 11268, 11269 })
    killQuest(9119, "manacradle", {
        { monster = "Crystalized Mana", item = "Crystal Shard", qty = 8 },
        { monster = "Elemental Attempt", item = "Elemental Drops", qty = 8 },
    })
    killQuest(9120, "manacradle", {
        { monster = "Dark Tainted Mana", item = "Dark Crystal", qty = 14 },
    })
    killQuest(9121, "manacradle", {
        { monster = "Darkness Elemental", item = "Darkness Dispelled", qty = 16 },
    })
    mapItemQuest(9122, "manacradle", { 11270 })
    mapItemQuest(9123, "manacradle", { 11271 }, {
        { monster = "Darkness Elemental", item = "Dark Shard", qty = 10 },
        { monster = "Dark Tainted Mana", item = "Dark Residue", qty = 10 },
    })
    killQuest(9124, "manacradle", {
        { monster = "Malgor", item = "Malgor Defeated", qty = 1 },
    })
    killQuest(9125, "manacradle", {
        { monster = "The Mainyu", item = "Mainyu Defeated", qty = 1 },
    })
    print("ManaCradle: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
