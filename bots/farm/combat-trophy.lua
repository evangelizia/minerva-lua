--- name: Combat Trophy
--- keywords: combat trophy, pvp, bludrut, brawl, trophy

-- Combat Trophy farm: a port of CoreFarms.BludrutBrawlBoss from the Skua
-- scripts (the Farm/CombatTrophy.cs standalone). Each round joins the
-- private room bludrutbrawl-999999, walks the transfer chain straight to
-- Captain1, clears whatever stands there and leaves to battleon-999999.
-- The intermediate rooms and the healers are skipped: the room is won on
-- arrival and the trophy comes either way, so killing the crew on the way
-- only costs time. Runs until the bag holds quant trophies (default 5000,
-- Skua's default); quest 792 in bots/join-legion.lua only needs 200.

local IS_MAIN = bot.isMain()

local M = {}
local DEFAULT_QUANT = 5000
local ITEM = "Combat Trophy"
local bankLoaded = false

local AMULETS = {
    "Mithril PvP Amulet +15000",
    "Diamond PvP Amulet +5500",
    "Platinum PvP Amulet +5000",
}

local function lower(text)
    return tostring(text or ""):lower()
end

local function qtyIn(list, name)
    local wanted = lower(name)
    local total = 0
    for _, row in pairs(list or {}) do
        if lower(row.name) == wanted then total = total + (row.qty or 1) end
    end
    return total
end

local function bagQty(name)
    return qtyIn(engine.inventory.items, name)
end

local function trophies()
    return bagQty(ITEM)
end

local function ensureBank()
    if bankLoaded then return end
    bankLoaded = true
    bot.inventory.bankLoad()
end

local function bankQty(name)
    return qtyIn(engine.inventory.bank, name)
end

local function alive()
    local hp = engine.player.hp
    return hp == nil or hp > 0
end

local function waitAlive()
    local waited = 0
    while not alive() and waited < 120000 do
        bot.wait(500)
        waited = waited + 500
    end
    return alive()
end

-- A transfer registers in the engine as soon as the server moves us, but
-- the client is still loading the new frame then, and a walk sent into the
-- loading screen never lands. Wait for the client's own entered flag
-- before walking again (headless has no bridge and walks by packet; the
-- guarded call simply returns there).
local function waitMapEntered()
    local spent = 0
    while spent < 10000 do
        local ok, entered = pcall(engine.call, "get", "world.mapEntered")
        if not ok or entered == true then return end
        spent = spent + bot.wait(250)
    end
end

local function isHost()
    return engine.player.mode == "host"
end

-- The cell the avatar is really in. A server-driven PvP transfer (mtcid) moves
-- the client without the client echoing a moveToCell back, so the engine's own
-- cell can stay on the frame we left; bot.cell reads the client's frame in
-- host mode, which is what the game itself reports.
local function here()
    return bot.cell() or "?"
end

-- The avatar's client-side position. The engine's own x/y stays at the
-- spawn pad's 0,0 in host mode (the server never echoes our mv back), so
-- arrival at a door can only be judged from the client itself.
local function localPos()
    local okX, x = pcall(engine.call, "get", "world.myAvatar.pMC.x")
    local okY, y = pcall(engine.call, "get", "world.myAvatar.pMC.y")
    if not okX or not okY then return nil, nil end
    return x, y
end

-- Steer-walk to a point, the way manual mobile play moves: small per-frame
-- steps that slide around props instead of one long simulated walk (which
-- wedges within pixels of the spawn pad in Enter0). Direction updates as
-- the avatar moves; a steerSend ahead of the avatar keeps the server's
-- tracked position walking beside the client one. Stops on arrival, on
-- the cell changing under us (a door auto-trigger), or on timeout.
local function hostSteer(x, y, cell)
    local lx, ly = localPos()
    if lx == nil then return nil, nil end
    local waited, still = 0, 0
    while waited < 8000 do
        if here() == cell then break end
        local dx, dy = x - lx, y - ly
        local dist = math.sqrt(dx * dx + dy * dy)
        if dist <= 24 then break end
        pcall(engine.call, "call", "world.myAvatar.pMC.steer", { dx, dy, 8 })
        local ahead = math.min(96, dist)
        pcall(engine.call, "call", "world.steerSend", {
            math.floor(lx + dx / dist * ahead + 0.5),
            math.floor(ly + dy / dist * ahead + 0.5),
        })
        bot.wait(250)
        waited = waited + 250
        local nx, ny = localPos()
        if nx == nil then break end
        -- Standing still against a prop the client will not path around:
        -- the door shot works from here, so stop steering instead of
        -- spending the rest of the timeout on the spot.
        if math.abs(nx - lx) < 2 and math.abs(ny - ly) < 2 then
            still = still + 250
            if still >= 1500 then
                lx, ly = nx, ny
                break
            end
        else
            still = 0
        end
        lx, ly = nx, ny
    end
    pcall(engine.call, "call", "world.myAvatar.pMC.steerStop", {})
    return lx, ly
end

-- Polls the client's cell until it is `cell`, so a transfer the server answers
-- in 300 ms does not cost the rest of a fixed sleep at the door.
local function waitCell(cell, timeout)
    local spent = 0
    if here() == cell then return true end
    while spent < timeout do
        spent = spent + bot.wait(250)
        if here() == cell then return true end
    end
    return here() == cell
end

-- PvP cells are frames inside the one bludrutbrawl area, reached through
-- doors by a server-verified transfer: the server tracks our position
-- from the mv packets, accepts the mtcid only beside the transfer point,
-- and moves us itself. Client-side cell jumps (moveToCell/tfer) only
-- switch the local screen — the server still has us at spawn, where
-- attacks on the next cell's monsters are invalid — so they are not used
-- here. Host mode steers to the door and fires the client's own mtcid
-- trigger; the raw mv + mtcid shot (Skua's PvPMove) is the fallback and
-- the headless path.
local function pvpMove(mtcid, cell, x, y)
    -- The position statement goes out before the door id, and the server
    -- reads them in that order on one socket. A first try is answered in a
    -- few hundred ms; a refused one is worth Skua's own 2.5 s patience before
    -- blaming the door.
    local gap = 800
    for attempt = 1, 8 do
        if here() == cell then
            waitMapEntered()
            return true
        end
        waitMapEntered()
        local lx, ly
        if isHost() then
            -- Walk the avatar toward the door so the transfer reads right on
            -- screen, then report that point as our position: the server
            -- checks where it last heard from us.
            lx, ly = hostSteer(x, y, cell)
            if waitCell(cell, 0) then
                waitMapEntered()
                return true
            end
            engine.send("mv", x, y, 8)
            bot.wait(gap)
            -- moveToCellByIDa is the client's own trigger and uses its own
            -- curRoom, so the room id and the packet match what it would send.
            pcall(engine.call, "call", "world.moveToCellByIDa", { mtcid })
            if waitCell(cell, 3000) then
                waitMapEntered()
                return true
            end
        end
        engine.send("mv", x, y, 8)
        bot.wait(gap)
        engine.send("mtcid", mtcid)
        if waitCell(cell, 3000) then
            waitMapEntered()
            return true
        end
        print("Combat Trophy: mtcid " .. mtcid .. " to " .. cell .. " refused (attempt "
            .. attempt .. ", local " .. tostring(lx) .. "," .. tostring(ly)
            .. ", target " .. x .. "," .. y .. ", here " .. here()
            .. ", engine " .. tostring(engine.player.cell) .. ")")
        bot.wait(500)
        gap = 2500
    end
    print("Combat Trophy: could not reach cell " .. cell .. " (in " .. here() .. ")")
    return here() == cell
end

-- Kill everything alive in the cell, the way PVPKilling does.
local function pvpKilling()
    for _ = 1, 25 do
        if not alive() then
            waitAlive()
            return false
        end
        local target = bot.monster(function() return true end)
        if not target then return true end
        bot.kill(target, { timeout = 120000 })
    end
    return alive()
end

local function equipAmulet()
    ensureBank()
    for _, amulet in ipairs(AMULETS) do
        if bagQty(amulet) > 0 or bankQty(amulet) > 0 then
            if bagQty(amulet) == 0 then
                bot.inventory.bankWithdraw(amulet)
                engine.waitUntil(function() return bagQty(amulet) > 0 end, 5000)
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
-- and the trophy landed.
local function round(before)
    bot.travelExact("bludrutbrawl-999999", "Enter0", "Spawn")
    engine.waitUntil(function() return lower(engine.player.map) == "bludrutbrawl" end, 15000)
    if lower(engine.player.map) ~= "bludrutbrawl" then
        print("Combat Trophy: bludrutbrawl did not load")
        return false
    end
    local function move(mtcid, cell, xlo, xhi, ylo, yhi)
        return pvpMove(mtcid, cell, math.random(xlo, xhi), math.random(ylo, yhi))
    end
    -- Straight to the last room: the doors on the way are only frames, and
    -- nothing in them has to die for the round to count.
    if not move(5, "Morale0C", 784, 862, 254, 274) then return false end
    if not move(4, "Morale0B", 786, 850, 262, 287) then return false end
    if not move(7, "Morale0A", 783, 857, 263, 293) then return false end
    if not move(9, "Crosslower", 777, 857, 254, 290) then return false end
    if not move(15, "Morale1A", 781, 858, 258, 290) then return false end
    if not move(23, "Morale1B", 782, 850, 259, 276) then return false end
    if not move(25, "Morale1C", 802, 865, 264, 286) then return false end
    if not move(28, "Captain1", 430, 537, 254, 255) then return false end

    -- The round is already won; whatever stands in the room is fought for the
    -- trophies it drops, captain or not.
    if not pvpKilling() then return false end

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
    if trophies() >= quant then
        print("Combat Trophy: already holding " .. trophies() .. " (target " .. quant .. ")")
        return true
    end
    ensureBank()
    if bankQty(ITEM) > 0 then
        print("Combat Trophy: withdrawing " .. bankQty(ITEM) .. " from the bank")
        bot.inventory.bankWithdraw(ITEM)
        engine.waitUntil(function() return bankQty(ITEM) == 0 end, 5000)
    end
    if trophies() >= quant then
        print("Combat Trophy: already holding " .. trophies() .. " (target " .. quant .. ")")
        return true
    end
    if lower(engine.player.map) == "bludrutbrawl" then
        bot.travel("whitemap")
    end
    bot.drop.register({ ITEM, "The Secret 4", "Yoshino's Citrine" })
    equipAmulet()
    print("Combat Trophy: farming to " .. quant .. " (holding " .. trophies() .. ")")

    local stalls = 0
    while trophies() < quant do
        bot.travelExact("battleon-999999")
        local before = trophies()
        round(before)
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
        if bagQty(side) > 0 then bot.inventory.bankDeposit(side) end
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
