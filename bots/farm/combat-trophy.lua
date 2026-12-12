--- name: Combat Trophy
--- keywords: combat trophy, pvp, bludrut, brawl, trophy

-- Combat Trophy farm: a port of CoreFarms.BludrutBrawlBoss from the Skua
-- scripts (the Farm/CombatTrophy.cs standalone). Each round joins the
-- private room bludrutbrawl-999999, walks the transfer chain to the
-- Captain, kills each crew on the way, and leaves to battleon-999999.
-- Runs until the bag holds quant trophies (default 5000, Skua's default);
-- quest 792 in bots/join-legion.lua only needs 200.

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

-- The avatar's client-side position. The engine's own x/y stays at the
-- spawn pad's 0,0 in host mode (the server never echoes our mv back), so
-- arrival at a door can only be judged from the client itself.
local function localPos()
    local okX, x = pcall(engine.call, "get", "world.myAvatar.pMC.x")
    local okY, y = pcall(engine.call, "get", "world.myAvatar.pMC.y")
    if not okX or not okY then return nil, nil end
    return x, y
end

-- The manual-play transfer, automated: walk to the door client-side, wait
-- until the avatar is actually there (or wedged), then fire the client's
-- own door trigger. The server accepts the mtcid when its tracked position
-- (fed by the walk's own mv) stands at the transfer point, and answers
-- with the resp that moves the client cell-side.
local function hostTransfer(mtcid, x, y)
    local lx, ly = localPos()
    if lx == nil then return nil, nil, nil end
    local accepted
    local ok, result = pcall(engine.call, "call", "world.walkToPoint", { x, y })
    if ok then accepted = result end
    local waited, still = 0, 0
    while waited < 8000 do
        bot.wait(250)
        waited = waited + 250
        local nx, ny = localPos()
        if nx == nil then break end
        if math.abs(nx - x) <= 24 and math.abs(ny - y) <= 24 then
            lx, ly = nx, ny
            break
        end
        if math.abs(nx - lx) < 0.5 and math.abs(ny - ly) < 0.5 then
            still = still + 250
            if still >= 1000 then break end
        else
            still = 0
        end
        lx, ly = nx, ny
    end
    pcall(engine.call, "call", "world.moveToCellByIDa", { mtcid })
    bot.wait(2500)
    return lx, ly, accepted
end

-- PvP cells transfer by packet, not by join. Host mode uses the manual
-- sequence above; the raw mv + mtcid shot (Skua's PvPMove) is the fallback
-- there and the only path headless. Retries until the cell actually
-- changes.
local function pvpMove(mtcid, cell, x, y)
    for attempt = 1, 5 do
        if engine.player.cell == cell then
            waitMapEntered()
            return true
        end
        waitMapEntered()
        local lx, ly, accepted
        if isHost() then
            lx, ly, accepted = hostTransfer(mtcid, x, y)
            if engine.player.cell == cell then
                waitMapEntered()
                return true
            end
        end
        engine.send("mv", x, y, 8)
        bot.wait(2500)
        engine.send("mtcid", mtcid)
        bot.wait(2500)
        if engine.player.cell == cell then
            waitMapEntered()
            return true
        end
        print("Combat Trophy: mtcid " .. mtcid .. " to " .. cell .. " refused (attempt "
            .. attempt .. ", local " .. tostring(lx) .. "," .. tostring(ly)
            .. ", walk " .. tostring(accepted)
            .. ", target " .. x .. "," .. y .. ", in " .. tostring(engine.player.cell) .. ")")
        bot.wait(1500)
    end
    print("Combat Trophy: could not reach cell " .. cell .. " (in " .. tostring(engine.player.cell) .. ")")
    return engine.player.cell == cell
end

local function killMonster(id)
    bot.kill(id, { timeout = 120000 })
    if not alive() then
        waitAlive()
        return false
    end
    return true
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
    print("Combat Trophy: no PvP amulet owned; killing the minions for the extra trophies")
    return nil
end

-- One pass through bludrutbrawl. True when the Captain fight finished.
local function round(before, killAds)
    bot.travelExact("bludrutbrawl-999999", "Enter0", "Spawn")
    engine.waitUntil(function() return lower(engine.player.map) == "bludrutbrawl" end, 15000)
    if lower(engine.player.map) ~= "bludrutbrawl" then
        print("Combat Trophy: bludrutbrawl did not load")
        return false
    end
    local function move(mtcid, cell, xlo, xhi, ylo, yhi)
        return pvpMove(mtcid, cell, math.random(xlo, xhi), math.random(ylo, yhi))
    end
    if not move(5, "Morale0C", 784, 862, 254, 274) then return false end
    if not move(4, "Morale0B", 786, 850, 262, 287) then return false end
    if not move(7, "Morale0A", 783, 857, 263, 293) then return false end
    if not move(9, "Crosslower", 777, 857, 254, 290) then return false end

    if killAds then
        if not move(14, "Crossupper", 399, 545, 255, 256) then return false end
        if not move(18, "Resource1A", 786, 860, 255, 274) then return false end
        if not pvpKilling() then return false end
        if not move(20, "Resource1B", 784, 852, 254, 293) then return false end
        if not pvpKilling() then return false end
        if not move(21, "Resource1A", 123, 189, 262, 297) then return false end
        if not move(19, "Crossupper", 122, 189, 258, 282) then return false end
        if not move(17, "Crosslower", 439, 536, 467, 470) then return false end
    end

    if not move(15, "Morale1A", 781, 858, 258, 290) then return false end
    if not killMonster(13) then return false end
    if not move(23, "Morale1B", 782, 850, 259, 276) then return false end
    if not killMonster(14) then return false end
    if not move(25, "Morale1C", 802, 865, 264, 286) then return false end
    if not killMonster(15) then return false end
    if not move(28, "Captain1", 430, 537, 254, 255) then return false end
    if not killMonster(16) then return false end

    bot.drop.pickup({ ITEM })
    engine.waitUntil(function() return trophies() > before or not alive() end, 30000)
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
    local amulet = equipAmulet()
    local killAds = opts.killAds
    if killAds == nil then killAds = amulet == nil end
    print("Combat Trophy: farming to " .. quant .. " (holding " .. trophies()
        .. ", killAds " .. tostring(killAds) .. ")")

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
