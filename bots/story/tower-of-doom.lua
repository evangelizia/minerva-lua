--- name: Tower of Doom
--- keywords: tower of doom, towerofdoom, story, zoshi, dread klunk, dread arradia, dread moganth, dread kathool, creel, dread terror, dread warrior, dread avatar, dread fang, slugbutter
--- input[End at floor]: number, 10

-- Tower of Doom story, ported from Story/TowerOfDoom.cs: quests
-- 3475-3484 (chain slot 159, one per floor) fought in r10 of
-- towerofdoom through towerofdoom10, in floor order. Skua moves
-- slot 159 to the quest's value and jumps straight to r10; on the
-- host that jump hits the locked screen ("complete all previous
-- floors before skipping any") and bounces back to Prison, so the
-- host tries the direct jump first and otherwise walks the screens
-- in the order the room places them: each unlocks after its placed
-- monsters have been defeated once, then the boss cell opens. The
-- slot move alone does not open anything on the host. Headless
-- accounts have no frame lock and jump straight to r10 as Skua
-- does. Items and quantities come from the quest definitions.
-- Fights with the equipped class; Skua's Solo class swap is not
-- ported, so bring a solo-capable class for the higher floors.
--
-- A floor counts complete only on server truth: the engine's slot
-- 159 mirror or the quest's server status. The client slot can
-- run ahead of the server (an older run's updateChain faked it
-- client-side when the server refused the jump), and trusting it
-- skips floors the server then refuses to open. The host path
-- pulls the client slot back to the server's value before
-- judging, so a faked session replays the floors it only faked.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local LABEL = "TowerOfDoom"

local SLOT = 159

local FLOORS = {
    { floor = 1, id = 3475, map = "towerofdoom", monster = "Dread Klunk" },
    { floor = 2, id = 3476, map = "towerofdoom2", monster = "Dread Arradia" },
    { floor = 3, id = 3477, map = "towerofdoom3", monster = "Dread Moganth" },
    { floor = 4, id = 3478, map = "towerofdoom4", monster = "Dread Kathool" },
    { floor = 5, id = 3479, map = "towerofdoom5", monster = "Creel" },
    { floor = 6, id = 3480, map = "towerofdoom6", monster = "Dread Terror" },
    { floor = 7, id = 3481, map = "towerofdoom7", monster = "Dread Warrior" },
    { floor = 8, id = 3482, map = "towerofdoom8", monster = "Dread Avatar" },
    { floor = 9, id = 3483, map = "towerofdoom9", monster = "Dread Fang" },
    { floor = 10, id = 3484, map = "towerofdoom10", monster = "Slugbutter" },
}

-- The server's slot 159, from the engine mirror (packets), never
-- the client's own slot, which a faked updateChain can leave ahead.
local function serverSlot()
    if type(engine.questSlots) ~= "function" then return 0 end
    local slots = engine.questSlots()
    return (slots and slots[SLOT]) or 0
end

-- A floor is done when the server says so: its slot value reached
-- the floor, or the quest stands completed server-side. The
-- client-reading chainCompleted is not used here (see header).
local function floorComplete(entry, q)
    if serverSlot() >= entry.floor then return true end
    return q.status() == "completed"
end

-- Pull a faked-ahead client slot 159 back to the server's value,
-- so the client's own lock checks and bot.questValue read the
-- real progression again. Best effort: the completion check above
-- does not depend on the client agreeing.
local function syncClientSlot()
    if not bot.isHost() or not bot.setQuestValue then return end
    local server = serverSlot()
    if bot.questValue(SLOT) ~= server then
        bot.setQuestValue(SLOT, server, 5000)
    end
end

-- Screens whose latch opened this floor: defeating a screen's placed
-- monsters once unlocks its door for the rest of the room visit, even
-- though trash respawns seconds later. A set cell is walked through
-- without more kills; a failed advance clears the mark again.
local clearedScreens = {}

-- Maps whose direct boss-cell jump already bounced this run. The
-- attempt is expensive when the screen is locked (the same-area
-- transfer is refused as already-in-room and travel spends its
-- long move retry on it), so each floor pays it once, then walks.
local directJumpFailed = {}

-- The floor's screens in placement order, and the boss's cell: the
-- cell holding this floor's boss placement. Floors differ in their
-- first screen (towerofdoom opens on r1, towerofdoom2 on Enter,
-- which holds its first wave), so the order comes from the room's
-- placements rather than a fixed cell list.
local function floorLayout(entry)
    local rows = {}
    for id, row in pairs(engine.placements()) do
        rows[#rows + 1] = {
            id = tonumber(id) or 0, cell = row.cell, name = row.name,
        }
    end
    table.sort(rows, function(a, b) return a.id < b.id end)
    local bossCell = "r10"
    for _, row in ipairs(rows) do
        if row.name == entry.monster then bossCell = row.cell break end
    end
    local screens, seen = {}, {}
    for _, row in ipairs(rows) do
        if row.cell and row.cell ~= bossCell and not seen[row.cell] then
            seen[row.cell] = true
            screens[#screens + 1] = row.cell
        end
    end
    return screens, bossCell
end

local function moveTo(cell)
    if bot.cell() == cell then return true end
    local pad = "Left"
    if type(engine.resolvePad) == "function" then
        local called, resolved = pcall(engine.resolvePad, cell, "Left")
        if called and resolved then pad = resolved end
    end
    local arrived = bot.move(cell, pad, 4000)
    return arrived == true and bot.cell() == cell
end

-- A screen opens only once each of its placed monsters has been
-- defeated once: the map tracks defeats per placement (MonMapID),
-- so killing a respawn of the same monster twice does not count
-- twice, and a placement left alive keeps the door locked. Fight
-- every placement in the cell by id, waiting out respawns for the
-- ones already down.
local function killScreen(cell)
    local ids = {}
    for id, row in pairs(engine.placements()) do
        if row.cell == cell then ids[#ids + 1] = tonumber(id) end
    end
    table.sort(ids)
    for _, monId in ipairs(ids) do
        local monster, waited = bot.monster(monId, cell), 0
        while not monster and waited < 45000 do
            bot.wait(250)
            waited = waited + 250
            monster = bot.monster(monId, cell)
        end
        if monster then
            -- Match by MonMapID: a screen holds duplicate monster types, and
            -- a row matches by name, so it would fight a respawned twin and
            -- leave another placement alive, keeping the screen locked.
            bot.kill(monId, { timeout = 120000 })
        end
        if bot.cell() ~= cell then break end
    end
    -- The map records a cleared screen in the client session when
    -- its monster-death handler sees the whole wave down; on the
    -- host that update does not always land (arrMon fills in but
    -- the session flag stays false, and the next screen bounces
    -- back to Prison). Ask the timeline to record the clear it
    -- has already earned, the way the death handler does.
    if bot.cell() == cell and #ids >= 3 and bot.isHost() then
        pcall(engine.call, "call", "world.map.checkSessionVar",
            { ids[1], ids[2], ids[3] })
    end
end

local function walkToBossCell(entry)
    if bot.travel(entry.map) == false then
        return false, "could not join " .. entry.map
    end
    -- Some clients let a finished tower jump straight to the boss cell
    -- (headless always does; a host whose session locks are already open
    -- may too). Skua jumps straight to r10. Try that first and walk the
    -- screens only when the transfer bounces, instead of always making
    -- a completed run re-clear every screen from the first one.
    local _, directCell = floorLayout(entry)
    if not directJumpFailed[entry.map] and bot.cell() ~= directCell
        and bot.travel(entry.map, directCell, "Left")
        and bot.cell() == directCell then
        return true, directCell
    end
    directJumpFailed[entry.map] = true
    for _ = 1, 3 do
        local screens, bossCell = floorLayout(entry)
        if bot.cell() == bossCell then return true, bossCell end
        if #screens == 0 then
            bot.wait(500)
        end
        local start = 1
        for index, cell in ipairs(screens) do
            if bot.cell() == cell then start = index break end
        end
        local failed = false
        for index = start, #screens do
            local cell = screens[index]
            if bot.cell() ~= cell and not moveTo(cell) then
                failed = true
                break
            end
            if not clearedScreens[cell] then
                killScreen(cell)
            end
            if bot.cell() ~= cell then
                failed = true
                break
            end
            local nextCell = screens[index + 1] or bossCell
            if not moveTo(nextCell) then
                clearedScreens[cell] = nil
                failed = true
                break
            end
            clearedScreens[cell] = true
        end
        if not failed and bot.cell() == bossCell then
            return true, bossCell
        end
    end
    local _, bossCell = floorLayout(entry)
    if bot.cell() == bossCell then return true, bossCell end
    return false, "could not reach " .. bossCell .. " in " .. entry.map
end

local function killBoss(entry, need)
    local qty = need.qty or 1
    local bossCell
    bot.drop.add(need.item)
    while bot.inventory.count(need.item) < qty do
        if bossCell == nil or bot.cell() ~= bossCell then
            local walked, cellOrErr = walkToBossCell(entry)
            if not walked then return false, cellOrErr end
            bossCell = cellOrErr
        end
        bot.checkpoint()
        local monster = bot.monster(entry.monster)
        if monster then
            bot.kill(monster, { timeout = 600000 })
            bot.drop.pickup({ need.item })
        else
            bot.wait(500)
        end
    end
    return true
end

local function runFloorHost(entry, needs)
    clearedScreens = {}
    directJumpFailed = {}
    local accepted, acceptErr = Shared.acceptQuest(entry.id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. entry.id .. " did not accept: "
                .. tostring(acceptErr)
        end
        return true
    end
    if accepted.isAccepted and not accepted.isAccepted() then
        return false, "quest " .. entry.id
            .. " accept did not stick (not accepted server-side)"
    end
    for _, need in ipairs(needs) do
        local ok, err = killBoss(entry, need)
        if not ok then
            bot.checkpoint(nil)
            return false, "quest " .. entry.id .. " " .. tostring(err)
        end
    end
    bot.checkpoint(nil)
    local turned, turnErr = Shared.turnIn(accepted, {
        choice = accepted.rewardChoice(), register_rewards = true,
    })
    if not turned then
        return false, "quest " .. entry.id .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not floorComplete(entry, accepted) and not accepted.waitChain() then
        return false, "quest " .. entry.id .. " did not advance its chain slot"
    end
    return true
end

local function runFloor(entry)
    local q = bot.quest(entry.id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. entry.id .. " did not load: " .. tostring(why)
    end
    syncClientSlot()
    if floorComplete(entry, q) then
        print(LABEL .. ": floor " .. entry.floor .. " (" .. entry.monster
            .. ") already complete")
        return true
    end
    print(LABEL .. ": floor " .. entry.floor .. "/" .. #FLOORS .. " "
        .. entry.monster .. " (quest " .. entry.id .. ")")
    local data = q.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        return false, "quest " .. entry.id .. " has no turn-in requirements"
    end
    if bot.isHost() then
        return runFloorHost(entry, needs)
    end
    local _, updateErr = Shared.updateChain(entry.id)
    if updateErr then
        print(LABEL .. ": " .. tostring(updateErr))
    end
    local steps = {}
    for _, need in ipairs(needs) do
        steps[#steps + 1] = {
            map = entry.map, cell = "r10", pad = "Left",
            monster = entry.monster, item = need.item, qty = need.qty or 1,
        }
    end
    -- skipCompleted is false because updateChain just moved slot 159 to
    -- this quest's own value, which reads as chain-complete; the fight
    -- and turn-in still have to happen.
    return Class.runQuest(entry.id, steps, { skipCompleted = false })
end

-- Runs the tower in floor order through the given floor (default 10),
-- the way Skua's TowerProgress does.
function M.towerProgress(floor)
    floor = math.floor(tonumber(floor or 10) or 0)
    if FLOORS[floor] == nil then
        print(LABEL .. ": no tower floor " .. tostring(floor))
        return false
    end
    for index = 1, floor do
        local ok, err = runFloor(FLOORS[index])
        if not ok then
            print(LABEL .. ": " .. tostring(err))
            print(LABEL .. ": not complete")
            return false
        end
    end
    print(LABEL .. ": complete through floor " .. floor)
    return true
end

-- opts.floor ends the run at that floor; otherwise the End at floor
-- input (default 10) decides.
function M.main(opts)
    opts = opts or {}
    local floor = opts.floor
    if floor == nil then floor = MINERVA.inputs["End at floor"] end
    return M.towerProgress(floor)
end

-- Walks a fresh host route to a floor's boss cell (screens cleared
-- in order), for callers that need the boss cell without running the
-- floor quest itself (Dragon of Time's Dread Fang / Slugbutter hunts).
function M.walkToBoss(floor)
    local entry = FLOORS[floor]
    if not entry then return false, "no tower floor " .. tostring(floor) end
    clearedScreens = {}
    directJumpFailed = {}
    return walkToBossCell(entry)
end

if IS_MAIN then
    M.main()
end

return M
