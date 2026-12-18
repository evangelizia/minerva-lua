--- name: Void Refuge
--- keywords: story, nation, void refuge, voidrefuge, nulgath, carcano, gravelyn

-- Void Refuge, ported from Story/Nation/VoidRefuge.cs.
-- Quests 9522-9531 (chain slot 540) in the Void Refuge,
-- ending at Carnage. Quest 9532 (the Fiendish Remains farm
-- the Arcana Invoker merge registers) unlocks once this
-- chain is complete.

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
        error("VoidRefuge: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("VoidRefuge: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("VoidRefuge: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("VoidRefuge: " .. tostring(err), 0) end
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
            error("VoidRefuge: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("VoidRefuge: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(9531) then
        print("VoidRefuge: already complete")
        return
    end

    killQuest(9522, "voidrefuge", {
        { monster = "Lightguard Paladin", item = "Lightguard Inductee Talisman", qty = 9 },
    })
    killQuest(9523, "voidrefuge", {
        { monster = "Paladin Ascendant", item = "Gold Embellishment", qty = 6 },
    })
    mapItemQuest(9524, "voidrefuge", { 12572 }, {
        { monster = "Nation Caster", item = "Void Engraving", qty = 5 },
    })
    killQuest(9525, "voidrefuge", {
        { monster = "Nation Outrider", item = "Fiend Skull", qty = 10 },
    })
    mapItemQuest(9526, "voidrefuge", { 12573 }, {
        { monster = "Lightguard Paladin", item = "Paladin's Iudex Oath", qty = 6 },
        { monster = "Paladin Ascendant", item = "Ascendant's Iudex Oath", qty = 3 },
    })
    mapItemQuest(9527, "voidrefuge", { 12574 }, {
        { monster = "Nation Caster", item = "Void Tattoo", qty = 3 },
    })
    killQuest(9528, "voidrefuge", {
        { monster = "Nation Outrider", item = "Nation Brand", qty = 12 },
    })
    mapItemQuest(9529, "voidrefuge", { 12575, 12576, 12577 })
    killQuest(9530, "voidrefuge", {
        { monster = "Paladin Ascendant", item = "Shimmering Blood", qty = 4 },
        { monster = "Nation Outrider", item = "Caustic Blood", qty = 8 },
    })
    killQuest(9531, "voidrefuge", {
        { monster = "Carnage", item = "Carnage Defeated", qty = 1 },
    })
    print("VoidRefuge: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
