--- name: DoomPirate Haul Merge
--- keywords: doompirate haul, merge, doompirate, doomtech doomknight, gallaeons piece of eight, piece of eight, doom doubloon, talk like a pirate day, tlapd, dusk
--- select[Item]: DoomTech DoomKnight, Shadowscythe Admiral, Shadowspace Crewman, Shadowspace Empire Crewman, Empire Fleet Admiral's Hat, Empire Fleet Admiral's Locks, Shadowspace Crew Woman Locks, Shadowspace Crewman Hair, Serrated Crimson Cutlass, Serrated Cutlass, Serrated Crimson Cutlasses, Serrated Cutlasses, Empire Fleet Flintlock, Empire Fleet Flintlocks, Aerated Cloak, Dark Aerated Cloak, Gold Voucher 25k
--- input[Quantity]: number, 1

-- DoomPirate Haul merge shop (2330 in doompirate), a port of
-- Seasonal/TalkLikeaPirateDay/MergeShops/DoomPirateHaulMerge.cs.
-- Costs come from the shop row at runtime through lib.merge.
-- Taught costs: Gallaeon's Piece of Eight x8 for DoomTech
-- DoomKnight (Dead Men's Jumping, 9355: the eight Hydra Crew
-- MapIDs and Commander Gallaeon in r5, killed in Skua's order,
-- then one turn-in per piece), Doom Doubloon (Chasing Crimson
-- October, 9354: one Dented Naval Medal off MapID 3 per turn-in,
-- three doubloons a cycle), and Gold Voucher 25k bought with
-- held gold. Rows that turn in a same-shop row (the serrated
-- cutlasses, Shadowspace Empire Crewman, Dark Aerated Cloak)
-- recurse through the merge runner. The shop sits behind the
-- Doom Pirate storyline (9353, then 9354 to open 9355), which
-- prerequisites runs first, the way Skua's Storyline does.
--
-- Doompirate is a seasonal Talk Like a Pirate Day map: when it
-- cannot be joined the farms stop and say so, and rerunning in
-- season resumes from the bag. Skua's house-reset on death and
-- its registered-quest kill loop become an explicit
-- accept-hunt-turn-in cycle here (Shared.cycleQuest), and its
-- Solo class swaps are not ported: fights use the equipped
-- class, so bring a solo-capable one for Commander Gallaeon.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")

local PIECE = "Gallaeon's Piece of Eight"
local DOUBLOON = "Doom Doubloon"
local CREW_QTY = 8
local CREW_IDS = { 5, 4, 7, 6, 9, 8, 11, 10 }
local BOSS_ID = 12

local function huntMapId(map, mapId, item, qty)
    local arrived = bot.travel(map)
    if arrived == false then
        return false, "could not join " .. map
    end
    local cell
    for id, row in pairs(engine.placements()) do
        if tonumber(id) == mapId then
            cell = row.cell
            break
        end
    end
    if not cell then
        return false, "no placement for monster " .. mapId
    end
    return Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false })
end

-- Spare Hydra Heads (9353) and one Chasing Crimson October
-- (9354) open Dead Men's Jumping on slot 518. Both skip once
-- the slot has passed them.
local function ensureStoryline()
    local ok, err = Class.runQuest(9353, {
        { run = function()
            return huntMapId("doompirate", 1, "Silver Doubloon", 6)
        end },
    })
    if not ok then return false, err end
    ok, err = Class.runQuest(9354, {
        { run = function()
            return huntMapId("doompirate", 3, "Dented Naval Medal", 1)
        end },
    })
    if not ok then return false, err end
    return true
end

local function prerequisites()
    local ok, err = ensureStoryline()
    if not ok then
        print("DoomPirate Haul Merge: storyline failed: " .. tostring(err))
        return false
    end
    return true
end

local function waitForMonster(mapId, timeoutMs)
    local spent = 0
    while spent < timeoutMs do
        if bot.monster(mapId) then return true end
        spent = spent + bot.wait(500)
    end
    return bot.monster(mapId) ~= nil
end

-- One Dead Men's Jumping cycle of kills: crew in Skua's
-- MapID order, then Commander Gallaeon (MapID 12), the way
-- the room resets for the next cycle. Temp counts are
-- verified before the turn-in so a missing crew member
-- reports instead of refusing at the turn-in.
local function harvestPiece()
    local arrived = bot.travel("doompirate", "r5", "Left")
    if arrived == false then
        return false, "could not join doompirate (seasonal map: "
            .. "Talk Like a Pirate Day)"
    end
    bot.drop.add("Hydra Crew Defeated")
    bot.drop.add("Commander Gallaeon Defeated")
    bot.checkpoint()
    for _, id in ipairs(CREW_IDS) do
        if waitForMonster(id, 30000) then
            bot.kill(id, { timeout = 120000 })
            bot.drop.pickup({ "Hydra Crew Defeated" })
        end
    end
    if waitForMonster(BOSS_ID, 60000) then
        bot.kill(BOSS_ID, { timeout = 300000 })
        bot.drop.pickup({ "Commander Gallaeon Defeated" })
    end
    bot.checkpoint(nil)
    if bot.inventory.count("Hydra Crew Defeated") < CREW_QTY then
        return false, "only " .. bot.inventory.count("Hydra Crew Defeated")
            .. "/" .. CREW_QTY .. " Hydra Crew Defeated in doompirate r5"
    end
    if bot.inventory.count("Commander Gallaeon Defeated") < 1 then
        return false, "Commander Gallaeon Defeated did not land"
    end
    return true
end

local function farmPiece(item, quant)
    if Shared.ensureBag(item, quant) then return true end
    local ok, err = Shared.cycleQuest(9355, item, quant, nil, harvestPiece)
    if not ok then
        print("DoomPirateHaulMerge: farming " .. item .. " failed: "
            .. tostring(err))
        return false
    end
    return bot.inventory.count(item) >= quant
end

local function harvestMedal()
    return huntMapId("doompirate", 3, "Dented Naval Medal", 1)
end

local function farmDoubloon(item, quant)
    if Shared.ensureBag(item, quant) then return true end
    local ok, err = Shared.cycleQuest(9354, item, quant, nil, harvestMedal)
    if not ok then
        print("DoomPirateHaulMerge: farming " .. item .. " failed: "
            .. tostring(err))
        return false
    end
    return bot.inventory.count(item) >= quant
end

local Merge = require("lib.merge").create({
    label = "DoomPirate Haul Merge",
    shop = 2330,
    map = "doompirate",
    defaultItem = "DoomTech DoomKnight",
    prerequisites = prerequisites,
    ingredients = {
        ["Gallaeon's Piece of Eight"] = { kind = "farm", farm = farmPiece, id = 79413 },
        ["Doom Doubloon"] = { kind = "farm", farm = farmDoubloon, id = 79409 },
        ["Gold Voucher 25k"] = { kind = "voucher", size = "25k" },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
