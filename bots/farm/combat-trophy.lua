--- name: Combat Trophy
--- keywords: combat trophy, pvp, bludrut, brawl, trophy
--- select[Kill ads]: Yes, No

-- Combat Trophy farm: a port of CoreFarms.BludrutBrawlBoss from the Skua
-- scripts (the Farm/CombatTrophy.cs standalone). Each round joins the
-- private room bludrutbrawl-999999, walks the transfer chain and leaves
-- to battleon-999999. With Kill ads on (the default), the round takes
-- Skua's full route: Resource1A/B healers killed on the way in (back
-- out through Crossupper and the bottom Crosslower door), the
-- Morale1A-C brawlers (monsters 13-15) killed in their cells, then the
-- Captain1 captain (monster 16) — the full clear pays the crew trophies
-- on top of the captain's, at the cost of the longer route. Kill ads
-- off goes straight to Captain1 for the fast captain-only round. Runs
-- until the bag holds quant trophies (default 5000, Skua's default);
-- quest 792 in bots/join-legion.lua only needs 200.

local IS_MAIN = bot.isMain()

local M = {}
local DEFAULT_QUANT = 5000
local ITEM = "Combat Trophy"

local Shared = require("lib.shared")
local Pvp = require("lib.pvp")

local AMULETS = {
    "Mithril PvP Amulet +15000",
    "Diamond PvP Amulet +5500",
    "Platinum PvP Amulet +5000",
}

local function trophies()
    return bot.inventory.count(ITEM)
end

local here = Pvp.here
local alive = Pvp.alive
local waitAlive = Pvp.waitAlive

local function pvpMove(mtcid, cell, x, y)
    return Pvp.move(mtcid, cell, x, y, "Combat Trophy")
end

local function killCell()
    return Pvp.killCell("Combat Trophy")
end


-- The Captain1 boss: Team B Captain, MonMapID 16, the only monster placed
-- in that cell. The trophies drop only once it dies, so the round targets
-- it by id instead of killing whatever happens to read alive first: a
-- generic sweep returns success at once when nothing reads alive yet
-- (the roster lagging the transfer), and leaves without a kill.
local CAPTAIN_ID = 16
local CAPTAIN_CELL = "Captain1"

local function killCaptain()
    local waited = 0
    local target
    while waited < 30000 do
        target = bot.monster(CAPTAIN_ID, CAPTAIN_CELL)
        if target then break end
        if not alive() then waitAlive() end
        waited = waited + bot.wait(500)
    end
    if not target then
        print("Combat Trophy: captain (m" .. CAPTAIN_ID .. ") never appeared in "
            .. CAPTAIN_CELL .. " (here " .. here() .. ", engine "
            .. tostring(engine.player.cell) .. ")")
        return false
    end
    print("Combat Trophy: captain " .. tostring(target.name) .. " (m" .. target.id
        .. ") hp " .. tostring(target.hp) .. "/" .. tostring(target.hp_max))
    local result = bot.kill(target, { timeout = 120000 })
    print("Combat Trophy: captain fight: " .. tostring(result))
    if result ~= "killed" then
        if not alive() then waitAlive() end
        return false
    end
    return true
end


local function equipAmulet()
    bot.inventory.ensureBank()
    for _, amulet in ipairs(AMULETS) do
        if bot.inventory.count(amulet) > 0
            or bot.inventory.count(amulet, "bank") > 0 then
            if bot.inventory.count(amulet) == 0 then
                Shared.withdrawBank(amulet)
            end
            local ok, err = pcall(bot.inventory.equip, amulet)
            if ok then
                print("Combat Trophy: equipped " .. amulet)
                return amulet
            end
            print("Combat Trophy: could not equip " .. amulet .. ": " .. tostring(err))
            return nil
        end
    end
    print("Combat Trophy: no PvP amulet owned, entering anyway")
    return nil
end

-- One pass through bludrutbrawl. True when the last room was cleared
-- and the trophy landed. killAds takes Skua's full-clear route
-- (Resource healers in and back out, Morale brawlers down) before
-- the captain; without it the chain goes straight to Captain1.
local function round(before, killAds)
    local function enterBrawl()
        bot.travelExact("bludrutbrawl-999999", "Enter0", "Spawn")
        engine.waitUntil(function()
            return tostring(engine.player.map or ""):lower() == "bludrutbrawl"
        end, 15000)
        if tostring(engine.player.map or ""):lower() ~= "bludrutbrawl" then
            print("Combat Trophy: bludrutbrawl did not load")
            return false
        end
        return true
    end
    if not enterBrawl() then return false end
    local function move(mtcid, cell, xlo, xhi, ylo, yhi)
        return pvpMove(mtcid, cell, math.random(xlo, xhi), math.random(ylo, yhi))
    end
    -- The transfer chain to the last room. A leg that drifts into a
    -- wrong frame (see pvpMove) restarts the whole chain from Enter0
    -- with fresh random door points, a few times, before the round
    -- counts as a stall.
    local function chain()
        if not move(5, "Morale0C", 784, 862, 254, 274) then return false end
        if not move(4, "Morale0B", 786, 850, 262, 287) then return false end
        if not move(7, "Morale0A", 783, 857, 263, 293) then return false end
        if not move(9, "Crosslower", 777, 857, 254, 290) then return false end
        if killAds then
            if not move(14, "Crossupper", 399, 545, 255, 256) then return false end
            if not move(18, "Resource1A", 786, 860, 255, 274) then return false end
            if not killCell() then return false end
            if not move(20, "Resource1B", 784, 852, 254, 293) then return false end
            if not killCell() then return false end
            if not move(21, "Resource1A", 123, 189, 262, 297) then return false end
            if not move(19, "Crossupper", 122, 189, 258, 282) then return false end
            if not move(17, "Crosslower", 439, 536, 467, 470) then return false end
        end
        if not move(15, "Morale1A", 781, 858, 258, 290) then return false end
        if killAds and not killCell() then return false end
        if not move(23, "Morale1B", 782, 850, 259, 276) then return false end
        if killAds and not killCell() then return false end
        if not move(25, "Morale1C", 802, 865, 264, 286) then return false end
        if killAds and not killCell() then return false end
        if not move(28, "Captain1", 430, 537, 254, 255) then return false end
        return true
    end
    local reached = false
    for chainAttempt = 1, 3 do
        if chainAttempt > 1 then
            print("Combat Trophy: restarting the room chain (attempt "
                .. chainAttempt .. ")")
            if not enterBrawl() then return false end
        end
        if chain() then
            reached = true
            break
        end
    end
    if not reached then
        print("Combat Trophy: could not reach Captain1 (in " .. here() .. ")")
        return false
    end

    if not killCaptain() then return false end

    bot.drop.pickup({ ITEM })
    -- A round can end without a trophy (a lost match, a late reward); that is
    -- a stall the caller counts, not an error that ends the run.
    local waited = 0
    while trophies() <= before and alive() and waited < 30000 do
        waited = waited + bot.wait(500)
    end
    if not alive() then
        waitAlive()
        return false
    end
    return true
end

local function main(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    local killAds = opts.killAds
    if killAds == nil then
        killAds = (MINERVA.inputs and MINERVA.inputs["Kill ads"] or "Yes") == "Yes"
    end
    if trophies() >= quant then
        print("Combat Trophy: already holding " .. trophies() .. " (target " .. quant .. ")")
        return true
    end
    bot.inventory.ensureBank()
    if bot.inventory.count(ITEM, "bank") > 0 then
        print("Combat Trophy: withdrawing " .. bot.inventory.count(ITEM, "bank")
            .. " from the bank")
        Shared.withdrawBank(ITEM)
    end
    if trophies() >= quant then
        print("Combat Trophy: already holding " .. trophies() .. " (target " .. quant .. ")")
        return true
    end
    if tostring(engine.player.map or ""):lower() == "bludrutbrawl" then
        bot.travel("whitemap")
    end
    bot.drop.register({ ITEM, "The Secret 4", "Yoshino's Citrine" })
    equipAmulet()
    print("Combat Trophy: farming to " .. quant .. " (holding " .. trophies()
        .. ")" .. (killAds and ", full clear (Kill ads)" or ", captain only"))

    local stalls = 0
    while trophies() < quant do
        bot.travelExact("battleon-999999")
        local before = trophies()
        round(before, killAds)
        if trophies() > before then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                print("Combat Trophy: no progress at " .. trophies() .. "/" .. quant .. ", giving up")
                break
            end
        end
        print("Combat Trophy: " .. trophies() .. "/" .. quant)
    end

    for _, side in ipairs({ "Yoshino's Citrine", "The Secret 4" }) do
        if bot.inventory.count(side) > 0 then bot.inventory.bankDeposit(side) end
    end
    local done = trophies() >= quant
    print("Combat Trophy: " .. trophies() .. "/" .. quant .. (done and " reached" or " not reached"))
    return done
end

M.main = main

if IS_MAIN then
    main()
end

return M
