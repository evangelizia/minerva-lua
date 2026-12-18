--- name: Astravia Castle
--- keywords: story, elegy of madness, darkon, astravia, castle

-- Astravia Castle, ported from CoreAstravia.AstraviaCastle.
-- Quests 8247-8256 in Astravia Castle. Fights with the equipped
-- class; Skua's Solo class swap before 8256 is not ported.
-- Skua warns this chapter has bugged monsters and not to change
-- its code; the r3 hunts below keep its exact cells.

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
        error("AstraviaCastle: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("AstraviaCastle: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("AstraviaCastle: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("AstraviaCastle: " .. tostring(err), 0) end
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
            error("AstraviaCastle: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("AstraviaCastle: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(8256) then
        print("AstraviaCastle: already complete")
        return
    end

    killQuest(8247, "astraviacastle", {
        { cell = "r3", pad = "Left", item = "Key Pieces", qty = 9 },
    })
    mapItemQuest(8248, "astraviacastle", { 8891 }, {
        { cell = "r3", pad = "Left", item = "Creatures Shoo'd", qty = 6 },
    })
    mapItemQuest(8249, "astraviacastle", { 8892 }, {
        { monster = "Creature 20", item = "Transformed Guard Exterminated",
          qty = 4 },
    })
    mapItemQuest(8250, "astraviacastle", { 8893 }, {
        { cell = "r3", pad = "Left", item = "Creatures Repelled", qty = 9 },
    })
    mapItemQuest(8251, "astraviacastle", { 8894 }, {
        { cell = "r3", pad = "Left", item = "Creatures Defeated", qty = 6 },
    })
    killQuest(8252, "astraviacastle", {
        { monster = "Creature 20", item = "Storage Key", qty = 1 },
    })
    killQuest(8253, "astraviacastle", {
        { monster = "Astravian Royal Guard", item = "Guards Incapacitated",
          qty = 8 },
    })
    mapItemQuest(8254, "astraviacastle", { 8895 }, {
        { monster = "Storage Spider", item = "Spiders Exterminated", qty = 8 },
    })
    mapItemQuest(8255, "astraviacastle", { 8896 })
    killQuest(8256, "astraviacastle", {
        { monster = "The Sun", item = "The Sun Defeated", qty = 1 },
    })
    print("AstraviaCastle: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
