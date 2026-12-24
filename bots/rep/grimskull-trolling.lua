--- name: Grimskull Trolling REP
--- keywords: grimskull trolling, grimskull, rep, reputation, rank, grimgaol, gaol, cashfear, verata, necronomicon

-- Grimskull Trolling rank farm, a port of GrimskullTrollingRep /
-- Prototypes/Grimgaol (DoGrimGaol): queue the Grimgaol dungeon,
-- walk its cells killing every placed monster, turn in the rerun
-- quest for the Gaol Cleared temp item, repeat to rank 10. Each
-- run also takes the Beat Up Master daily once the first clear
-- grants the SkullCrusher badge.
--
-- Simplified from Skua: fights use the equipped class (bring a
-- strong solo-capable one), with none of Grimgaol's per-room
-- class swaps or custom skill rotations. The dungeon entry uses
-- the same dungeonQueue packet Skua sends; the boulder
-- prerequisites (9463-9465) run the DoomVault story, the Forge
-- Smite unlock and the J6 saga first, and the Scythe of Azalith
-- must already be owned (Infernal Arena merge), as in Skua.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")

local LABEL = "Grimskull Trolling REP"
local FACTION = "Grimskull Trolling"
local FIRST_QUEST = 9466
local RERUN_QUEST = 9467
local RERUN_LEGEND_QUEST = 9468
local DAILY_QUEST = 9469
local GAOL_CLEARED = "Grimskull's Gaol Cleared"
local BEAT_UP = "Grimskull Beat Up"
local SCYTHE = "Scythe of Azalith"
local DUNGEON_MAP = "grimgaol"
local DUNGEON_QUEUE = "grimgaol-100000"

local CELLS = {
    "Enter", "r2", "r3", "r4", "r5", "r6",
    "r7", "r8", "r9", "r10", "r11", "r12", "r12a",
}

local function nameKey(text)
    local collapsed = tostring(text or ""):gsub("%s+", " ")
    return collapsed:match("^%s*(.-)%s*$"):lower()
end

local function chainDone(id)
    local q = bot.quest(id)
    local known = q.ensureKnown()
    if not known then return false end
    return Shared.chainCompleted(q)
end

local function runSaga(label, fn)
    local called, result = pcall(fn)
    if not called then
        print(LABEL .. ": " .. label .. " failed: " .. tostring(result))
        return false
    end
    if result == false then
        print(LABEL .. ": " .. label .. " did not complete")
        return false
    end
    return true
end

local function boulderQuest(id, steps)
    local ok, err = Class.runQuest(id, steps, { skipCompleted = false })
    if not ok then
        print(LABEL .. ": quest " .. id .. " failed: " .. tostring(err))
    end
    return ok
end

-- The boulder chain (9463-9465) that opens the gaol: DoomVault
-- story, the Smite enhancement item, the Scythe of Azalith and
-- J6's Hammer, each clicked on the blue arrow in gaolcell.
local function prerequisites()
    if chainDone(9465) then return true end
    local DoomVault = require("bots.story.doomvault.doomvault")
    if not runSaga("DoomVault story", function() return DoomVault.main() end) then
        return false
    end
    if not chainDone(9463) then
        local Forge = require("bots.enhancement.00-unlock-forge-enchantment")
        if not runSaga("Forge Smite unlock", function() return Forge.smite() end) then
            return false
        end
        if not boulderQuest(9463, {
            { run = function()
                return Shared.buyAndWait(2142, "forge", 70990, 1)
            end },
            { map = "gaolcell", collect = {
                { send = 12327, item = "Boulder Smited", qty = 1 },
            } },
        }) then return false end
    end
    if not chainDone(9464) then
        if not bot.inventory.owns(SCYTHE) then
            print(LABEL .. ": bring \"" .. SCYTHE .. "\" owned "
                .. "(Infernal Arena merge) for quest 9464, then rerun")
            return false
        end
        if not boulderQuest(9464, {
            { map = "gaolcell", collect = {
                { send = 12328, item = "Boulder Struck", qty = 1 },
            } },
        }) then return false end
    end
    if not chainDone(9465) then
        local J6Saga = require("bots.story.j6-saga")
        if not runSaga("J6 saga", function() return J6Saga.main() end) then
            return false
        end
        if not boulderQuest(9465, {
            { run = function()
                return Shared.buyAndWait(194, "hyperspace", "J6's Hammer", 1)
            end },
            { map = "gaolcell", collect = {
                { send = 12329, item = "Boulder Smashed", qty = 1 },
            } },
        }) then return false end
    end
    return true
end

local function resolvePad(cell)
    if type(engine.resolvePad) == "function" then
        local ok, resolved = pcall(engine.resolvePad, cell, "Left")
        if ok and resolved then return resolved end
    end
    return "Left"
end

local function moveTo(cell)
    if bot.cell() == cell then return true end
    local ok = bot.move(cell, resolvePad(cell), 4000)
    return ok == true and bot.cell() == cell
end

local function enterDungeon()
    bot.travel("whitemap")
    engine.send("dungeonQueue", DUNGEON_QUEUE)
    local spent = 0
    while spent < 15000 do
        local map = engine.player.map
        if map and nameKey(map) == DUNGEON_MAP then
            break
        end
        spent = spent + bot.wait(250)
    end
    if not engine.player.map
        or nameKey(engine.player.map) ~= DUNGEON_MAP then
        print(LABEL .. ": dungeon queue did not answer, joining "
            .. DUNGEON_MAP .. " directly")
        if bot.travel(DUNGEON_MAP) == false then
            return false, "could not join " .. DUNGEON_MAP
        end
    end
    local cell = bot.cell() or ""
    if cell:lower():find("cut", 1, true) then
        moveTo("Enter")
    end
    return true
end

local function killCell(cell)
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
            bot.kill(monId, { timeout = 120000 })
        end
        if bot.cell() ~= cell then break end
    end
end

local function runGaol()
    bot.drop.add({ GAOL_CLEARED, BEAT_UP })
    bot.checkpoint()
    for _, cell in ipairs(CELLS) do
        if bot.inventory.count(GAOL_CLEARED, { temp = true }) >= 1 then
            break
        end
        local arrived = false
        for _ = 1, 3 do
            if moveTo(cell) then
                arrived = true
                break
            end
            bot.wait(500)
        end
        if not arrived then
            bot.checkpoint(nil)
            return false, "could not reach cell " .. cell
        end
        killCell(cell)
    end
    local cleared = bot.inventory.count(GAOL_CLEARED, { temp = true }) >= 1
    if not cleared then
        local spent = 0
        while spent < 30000 do
            if bot.inventory.count(GAOL_CLEARED, { temp = true }) >= 1 then
                cleared = true
                break
            end
            spent = spent + bot.wait(250)
        end
    end
    bot.checkpoint(nil)
    if not cleared then
        return false, "dungeon finished without " .. GAOL_CLEARED
    end
    return true
end

local function turnInIfReady(questId)
    local q = bot.quest(questId)
    if not q.isAccepted() then return true end
    local turned, err = Shared.turnIn(q, { wait_rewards = false })
    if not turned then
        return false, "quest " .. questId .. " turn-in failed: "
            .. tostring(err)
    end
    return true
end

local function runOnce()
    local first = not chainDone(FIRST_QUEST)
    local rerunId = FIRST_QUEST
    if not first then
        rerunId = engine.player.upgraded and RERUN_LEGEND_QUEST
            or RERUN_QUEST
    end
    local rq, rerr = Shared.acceptQuest(rerunId)
    if not rq then
        return false, "quest " .. rerunId .. " did not accept: "
            .. tostring(rerr)
    end
    local dailyAccepted = false
    if not first then
        local dq = bot.quest(DAILY_QUEST)
        if dq.ensureKnown() and not dq.isDailyComplete() then
            local accepted = Shared.acceptQuest(DAILY_QUEST)
            dailyAccepted = accepted ~= nil
        end
    end
    local entered, enterErr = enterDungeon()
    if not entered then return false, enterErr end
    local ok, err = runGaol()
    if not ok then return false, err end
    local turned, turnErr = turnInIfReady(rerunId)
    if not turned then return false, turnErr end
    if dailyAccepted then
        local turnedDaily, dailyErr = turnInIfReady(DAILY_QUEST)
        if not turnedDaily then return false, dailyErr end
    end
    local standing = bot.faction(FACTION)
    print(LABEL .. ": rank " .. standing.rank .. ", rep "
        .. standing.rep .. ", " .. standing.remaining .. " to next")
    return true
end

function M.main(rank)
    local target = rank or 10
    local standing = bot.faction(FACTION)
    if standing.rank >= target then
        print(LABEL .. ": already rank " .. standing.rank)
        return true
    end
    if not prerequisites() then return false end
    local stalls = 0
    while bot.faction(FACTION).rank < target do
        local before = bot.faction(FACTION).rep
        local ok, err = runOnce()
        if not ok then
            print(LABEL .. ": " .. tostring(err))
            return false
        end
        if bot.faction(FACTION).rep <= before then
            stalls = stalls + 1
            if stalls >= 2 then
                return false, "no reputation gained in 2 gaol runs"
            end
        else
            stalls = 0
        end
    end
    print(LABEL .. ": rank " .. target .. " reached")
    return true
end

if IS_MAIN then
    M.main()
end

return M
