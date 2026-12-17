--- name: DoomVault Story
--- keywords: doomvault, doom vault, story, binky, raxgore, door
--- select[End at]: Full story, Binky door, Unlock DoomVault B

-- DoomVault (A) story, ported from Story/DoomVault.cs: quests 2952-3008
-- (chain slot 126) fought through doomvault by monster placement id, the
-- way Skua's HuntMonsterMapID does. The doors between sections only open
-- once the quest before them is actually turned in, so moving the chain
-- slot forward on its own is not enough to reach Binky: run through quest
-- 2954 (M.binkyDoor) to open his door at r5, or through 3008 (the full
-- story) to the end. Hunts never time out. The map is full of lever doors
-- and first-entry cutscene throws into initRoom (Enter, r5, r8, r10, r14,
-- r36): levers only block walking, so transfer spawns in the target cell
-- need no clicks, and enterCell re-enters after a throw. DoomVault B is
-- gated by the Troll Bridge achievement (ia0/18), normally earned by
-- stepping on the r22 bridge plate 100 times; M.unlockDoomvaultB grants
-- it directly instead.

local IS_MAIN = bot.isMain()

local M = {}
local MAP = "doomvault"
local BINKY_DOOR_QUEST = 2954
local FULL_STORY_QUEST = 3008

local Shared = require("lib.shared")

local STEPS = {
    { id = 2952, mapId = 1, item = "Soldier Slain", qty = 5 },
    { id = 2953, mapId = 4, item = "Fighter Slain", qty = 6 },
    { id = 2954, mapId = 6, item = "Mage Slain", qty = 10 },
    { id = 2955, cutscene = "r8", mapId = 13, item = "Shelleton Slain", qty = 8 },
    { id = 2965, cutscene = "r10", mapId = 18, item = "Spyball Slain", qty = 6 },
    { id = 2966, cutscene = "r14", cell = "r14", item = "Hand of the Princess", qty = 1 },
    { id = 2967, mapId = 22, item = "Ectomancer Slain", qty = 10 },
    { id = 2968, mapId = 25, item = "Stone Key", qty = 1 },
    { id = 2969, mapId = 30, item = "Grim Soul", qty = 50 },
    { id = 2970, mapId = 34, item = "Princess Key", qty = 1 },
    { id = 2971, cutscene = "r24", mapId = 37, item = "Angler Slain", qty = 1 },
    { id = 2974, mapId = 38, item = "Mage Slain", qty = 5 },
    { id = 2981, mapId = 45, item = "Lich Slain", qty = 3 },
    { id = 2982, mapId = 48, item = "Fighter Slain", qty = 7 },
    { id = 2983, mapId = 51, item = "Ectomancer Slain", qty = 3 },
    { id = 3006, mapId = 54, item = "Shelleton Slain", qty = 3 },
    { id = 3007, mapId = 58, item = "Raxgore's Key", qty = 1 },
    { id = 3008, cutscene = "r36", mapId = 60, item = "King Slayer", qty = 1 },
}

local function chainCompleted(q)
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return q.isCompleted() end
    return bot.questValue(data.slot) >= (data.value or 0)
end

local function placementCell(mapId)
    for id, row in pairs(engine.placements()) do
        if tonumber(id) == mapId then return row.cell end
    end
    return nil
end

-- Entering some sections first throws the avatar into the initRoom
-- cutscene cell; that visit sets the map's seen-it flag for the section,
-- so entering again sticks. Skua's CutSceneFixer does the same jump back.
local function enterCell(cell)
    for _ = 1, 3 do
        local called, arrived = pcall(bot.travel, MAP, cell, "Left")
        if bot.cell() == cell then
            bot.wait(300)
            if bot.cell() == cell then return true end
        end
        if bot.cell() ~= "initRoom" then
            if not called then return false, tostring(arrived) end
            if arrived == false then return false, "could not reach " .. cell end
        end
        bot.wait(250)
    end
    return false, "could not reach " .. cell
end

local function huntMapId(mapId, item, qty)
    local arrived = bot.travel(MAP)
    if arrived == false then return false, "could not join " .. MAP end
    local cell = placementCell(mapId)
    if not cell then return false, "no placement for monster " .. mapId end
    local entered, enterErr = enterCell(cell)
    if not entered then return false, enterErr end
    return Shared.huntInCell(MAP, cell, "Left", mapId, item, qty, { timeout = false })
end

local function runQuest(step)
    local q = bot.quest(step.id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. step.id .. " did not load: " .. tostring(why)
    end
    if chainCompleted(q) then
        print("DoomVault: quest " .. step.id .. " is already completed")
        return true
    end
    local accepted, acceptErr = Shared.acceptQuest(step.id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. step.id .. " did not accept: " .. tostring(acceptErr)
        end
        return true
    end
    q = accepted
    if step.cutscene then
        local entered, enterErr = enterCell(step.cutscene)
        if not entered then
            return false, "quest " .. step.id .. " " .. tostring(enterErr)
        end
    end
    local ok, err
    if step.cell then
        ok, err = Shared.huntInCell(MAP, step.cell, "Left", nil, step.item, step.qty,
            { timeout = false })
    else
        ok, err = huntMapId(step.mapId, step.item, step.qty)
    end
    if not ok then
        return false, "quest " .. step.id .. " " .. tostring(err or "step failed")
    end
    local turned, turnErr = Shared.turnIn(q,
        { choice = q.rewardChoice(), register_rewards = true })
    if not turned then
        return false, "quest " .. step.id .. " turn-in failed: " .. tostring(turnErr)
    end
    local data = q.data()
    if data and data.slot and data.slot > 0 and not chainCompleted(q) then
        if not q.waitChain() then
            return false, "quest " .. step.id .. " did not advance its chain slot"
        end
    end
    return true
end

local function runThrough(through)
    local valid = false
    for _, step in ipairs(STEPS) do
        if step.id == through then valid = true break end
    end
    if not valid then
        print("DoomVault: no doomvault quest " .. tostring(through))
        return false
    end
    if chainCompleted(bot.quest(through)) then
        print("DoomVault: already complete through quest " .. through)
        return true
    end
    print("DoomVault: running quests 2952-" .. through)
    for _, step in ipairs(STEPS) do
        local ok, err = runQuest(step)
        if not ok then
            print("DoomVault: " .. tostring(err))
            return false
        end
        if step.id == through then break end
    end
    print("DoomVault: complete through quest " .. through)
    return true
end

-- Enters a cell, catching a first-entry initRoom throw and re-entering
-- once the map's seen-it flag is set.
M.enterCell = enterCell

-- Runs the story through quest 2954, which opens Binky's door (r5).
function M.binkyDoor()
    return runThrough(BINKY_DOOR_QUEST)
end

local function trollBridgeGranted()
    local ok, has = pcall(engine.call, "call", "world.getAchievement", { "ia0", 18 })
    if ok then return tonumber(has) end
    return nil
end

local function waitTrollBridge()
    for _ = 1, 12 do
        if trollBridgeGranted() == 1 then return true end
        bot.wait(250)
    end
    return trollBridgeGranted() == 1
end

-- Grants the Troll Bridge achievement (ia0/18) that gates DoomVault B
-- without walking the r22 bridge plate 100 times. On the host the plate
-- increments a client session counter the r22 frame script checks on
-- entry, so set the counter, enter r22, and let the map grant it; fall
-- back to calling the client's own setAchievement directly. Headless has
-- no client session or frame scripts, so send the same packet the client
-- sends at 100 crossings (the server records it; nothing here can read
-- the achievement back).
function M.unlockDoomvaultB()
    if bot.isHost() then
        if trollBridgeGranted() == 1 then
            print("DoomVault: Troll Bridge already granted")
            return true
        end
        local called, arrived = pcall(bot.travel, MAP)
        if not called or arrived == false then
            print("DoomVault: could not join " .. MAP .. " for the Troll Bridge grant")
            return false
        end
        pcall(engine.call, "set",
            "world.objSession.objFoundGrimskullItem.r22count", 100)
        enterCell("r22")
        if waitTrollBridge() then
            print("DoomVault: Troll Bridge granted")
            return true
        end
        pcall(engine.call, "call", "world.setAchievement", { "ia0", 18 })
        if waitTrollBridge() then
            print("DoomVault: Troll Bridge granted")
            return true
        end
        print("DoomVault: Troll Bridge achievement did not grant")
        return false
    end
    engine.send("setAchievement", "ia0", 18, 1)
    print("DoomVault: Troll Bridge achievement sent (headless, unverifiable here)")
    return true
end

-- opts.through ends the run at that quest (default: the full story, or the
-- End at input when run as the entry script).
function M.main(opts)
    opts = opts or {}
    local through = opts.through
    if through == nil and MINERVA.inputs["End at"] == "Binky door" then
        through = BINKY_DOOR_QUEST
    end
    if through == nil and MINERVA.inputs["End at"] == "Unlock DoomVault B" then
        if not runThrough(FULL_STORY_QUEST) then return false end
        return M.unlockDoomvaultB()
    end
    return runThrough(through or FULL_STORY_QUEST)
end

if IS_MAIN then
    M.main()
end

return M
