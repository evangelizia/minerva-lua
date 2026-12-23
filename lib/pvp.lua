-- pvp.lua: server-verified transfers between PvP cells (frames inside
-- one area: bludrutbrawl, dagepvp), the shared machinery behind
-- bots/farm/combat-trophy and bots/farm/legion/dage-pvp.
--
-- PvP cells are reached through doors by a server-verified transfer:
-- the server tracks our position from the mv packets, accepts the
-- mtcid only beside the transfer point, and moves us itself.
-- Client-side cell jumps (moveToCell/tfer) only switch the local
-- screen — the server still has us at the previous cell, where
-- attacks on the next cell's monsters are invalid — so they are not
-- used here. Host mode steers to the door and fires the client's own
-- mtcid trigger; the raw mv + mtcid shot (Skua's PvPMove) is the
-- fallback and the headless path.
--
--   Pvp.move(mtcid, cell, x, y, label)  -- one door transfer
--   Pvp.killCell(label)                 -- clear the current cell
--   Pvp.here() / Pvp.alive() / Pvp.waitAlive()

local M = {}

function M.alive()
    local hp = engine.player.hp
    return hp == nil or hp > 0
end

function M.waitAlive()
    local waited = 0
    while not M.alive() and waited < 120000 do
        bot.wait(500)
        waited = waited + 500
    end
    return M.alive()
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

-- The cell the avatar is really in. A server-driven PvP transfer (mtcid) moves
-- the client without the client echoing a moveToCell back, so the engine's own
-- cell can stay on the frame we left; bot.cell reads the client's frame in
-- host mode, which is what the game itself reports.
function M.here()
    return bot.cell() or "?"
end
local here = M.here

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
    -- Any frame change stops the walk, not only the target's: a straight
    -- steer across a room can cross another door's trigger on the way,
    -- and carrying on in the next room just walks through its doors too.
    local startCell = here()
    local waited, still = 0, 0
    while waited < 8000 do
        if here() ~= startCell then break end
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

function M.move(mtcid, cell, x, y, label)
    label = label or "PvP"
    -- The position statement goes out before the door id, and the server
    -- reads them in that order on one socket. A first try is answered in a
    -- few hundred ms; a refused one is worth Skua's own 2.5 s patience before
    -- blaming the door.
    local gap = 800
    -- The frame the move starts in. Ending in any other frame than the
    -- start or the target means the walk crossed a different door on
    -- the way (see hostSteer): retrying the mtcid from there only fires
    -- it in a room that has no such door, so fail the move at once and
    -- let the caller restart its chain from the entry frame.
    local startCell = here()
    local function drifted()
        return startCell ~= "?" and here() ~= startCell and here() ~= cell
    end
    local function driftLog()
        print(label .. ": drifted to " .. here() .. " heading for "
            .. cell .. " from " .. startCell .. ", restarting the chain")
    end
    for attempt = 1, 8 do
        if here() == cell then
            waitMapEntered()
            return true
        end
        if drifted() then
            driftLog()
            return false
        end
        waitMapEntered()
        local lx, ly
        if bot.isHost() then
            -- Walk the avatar toward the door so the transfer reads right on
            -- screen, then report that point as our position: the server
            -- checks where it last heard from us.
            lx, ly = hostSteer(x, y, cell)
            if waitCell(cell, 0) then
                waitMapEntered()
                return true
            end
            if drifted() then
                driftLog()
                return false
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
            if drifted() then
                driftLog()
                return false
            end
        end
        engine.send("mv", x, y, 8)
        bot.wait(gap)
        engine.send("mtcid", mtcid)
        if waitCell(cell, 3000) then
            waitMapEntered()
            return true
        end
        if drifted() then
            driftLog()
            return false
        end
        print(label .. ": mtcid " .. mtcid .. " to " .. cell .. " refused (attempt "
            .. attempt .. ", local " .. tostring(lx) .. "," .. tostring(ly)
            .. ", target " .. x .. "," .. y .. ", here " .. here()
            .. ", engine " .. tostring(engine.player.cell) .. ")")
        bot.wait(500)
        gap = 2500
    end
    print(label .. ": could not reach cell " .. cell .. " (in " .. here() .. ")")
    return here() == cell
end

-- Skua's PVPKilling: clear every living monster in the current cell.
-- A death answers false so the caller restarts its chain from the
-- entry frame, the way Skua restarts on death during a PvP round.
function M.killCell(label)
    label = label or "PvP"
    for _ = 1, 40 do
        if not M.alive() then
            M.waitAlive()
            return false
        end
        local target = bot.monster(function() return true end, here())
        if not target then return true end
        local result = bot.kill(target, { timeout = 120000 })
        if result == "player_dead" then
            M.waitAlive()
            return false
        end
        if result ~= "killed" and result ~= "target_lost" then
            print(label .. ": " .. tostring(target.name)
                .. " fight: " .. tostring(result))
            return false
        end
    end
    print(label .. ": too many monsters in " .. here())
    return false
end

M.waitMapEntered = waitMapEntered
M.waitCell = waitCell

return M
