--- name: Eridani
--- keywords: story, elegy of madness, darkon, eridani, astravia

-- Eridani, ported from CoreAstravia.Eridani. Quests 7769-7779
-- in Eridani. Fights with the equipped class; Skua's Solo
-- class swap before 7779 is not ported.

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
        error("Eridani: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Eridani: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Eridani: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Eridani: " .. tostring(err), 0) end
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
            error("Eridani: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Eridani: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function huntMapId(map, mapId, item, qty)
    bot.travel(map)
    local cell
    for id, row in pairs(engine.placements()) do
        if tonumber(id) == mapId then
            cell = row.cell
            break
        end
    end
    if not cell then
        error("Eridani: no placement for monster " .. mapId, 0)
    end
    local ok, err = Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false })
    if not ok then
        error("Eridani: hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

local function run()
    if completedBefore(7779) then
        print("Eridani: already complete")
        return
    end

    bot.travel("garden")
    bot.wait(2000)

    mapItemQuest(7769, "eridani", { 7783 }, {
        { monster = "Maggot-Like Creature", item = "Creature Slain", qty = 2 },
    })
    killQuest(7770, "eridani", {
        { cell = "Enter", pad = "Spawn", monster = "Maggot-Like Creature",
          item = "Dress Scraps", qty = 5 },
    })
    killQuest(7771, "eridani", {
        { cell = "r10", pad = "Right", monster = "Rat-Like Creature",
          item = "Rats Exterminated", qty = 5 },
    })
    killQuest(7772, "eridani", {
        { cell = "r10", pad = "Right", monster = "Bat-Like Creature",
          item = "Meat Cuts", qty = 5 },
    })
    killQuest(7773, "eridani", {
        { monster = "Wolf-Like Creature", item = "Wolf Hunted", qty = 8 },
    })

    if not completedBefore(7774) then
        local q = accept(7774)
        if q then
            huntMapId("eridani", 3, "Rat-Like Creature Slain", 1)
            huntMapId("eridani", 13, "Bat-Like Creature Slain", 1)
            huntMapId("eridani", 1, "Maggot-Like Creatures Slain", 2)
            local ok, err = collectForQuest(q, "eridani", { 7784 })
            if not ok then
                error("Eridani: quest 7774 " .. tostring(err), 0)
            end
            turnIn(q)
        end
    end

    mapItemQuest(7775, "eridani", { 7785 }, {
        { monster = "Wolf-Like Creature", item = "Wolf-Like Creature Slain",
          qty = 2 },
    })

    -- Skua sets AttackWithoutTarget for 7776-7777; huntMapId targets the
    -- placement by MonMapID directly, as HuntMonsterMapID itself does.
    if not completedBefore(7776) then
        local q = accept(7776)
        if q then
            huntMapId("eridani", 8, "Creature 15 Hunted", 1)
            huntMapId("eridani", 11, "Creature 16 Hunted", 1)
            huntMapId("eridani", 5, "Creature 34 Hunted", 7)
            turnIn(q)
        end
    end

    if not completedBefore(7777) then
        local q = accept(7777)
        if q then
            huntMapId("eridani", 17, "Creature 30 Hunted", 1)
            huntMapId("eridani", 2, "Creature 31 Hunted", 1)
            turnIn(q)
        end
    end

    mapItemQuest(7778, "eridani", { 7786 }, {
        { monster = "Door", item = "Door", qty = 1 },
    })
    killQuest(7779, "eridani", {
        { monster = "Creature 6", item = "Creature 6 Hunted", qty = 1 },
    })
    print("Eridani: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
