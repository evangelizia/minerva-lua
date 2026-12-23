--- name: Dage PvP
--- keywords: dagepvp, dage pvp, legion combat trophy, technique observed, sword scroll fragment, blademaster sword scroll, yami no ronin
--- input[Legion Combat Trophy]: number, 400
--- input[Techniques]: number, 50
--- input[Scroll Fragments]: number, 1000

-- Dage PvP farm: a port of CoreLegion.DagePvP from the Skua
-- scripts. Each round joins dagepvp-999999, walks the transfer
-- chain (through the scroll area in r7/r10/r11 while fragments
-- are still needed), kills the r15 boss (monster 27) for Legion
-- Combat Trophies and Techniques Observed, then leaves to
-- battleon-999999 and repeats until every quota is held. The
-- non-Legion Yami no Ronin path (quest 7410) is the main caller:
-- DagePvP(400, 50, 1000). Fights with the solo set when one is
-- saved (Skua equips the Solo class); crew cells on the boss
-- route are skipped unless opts.soloBoss is false, which clears
-- them the way Skua's PVPKilling does.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "DagePvP"
local MAP = "dagepvp"
local TROPHY = "Legion Combat Trophy"
local TECHNIQUE = "Technique Observed"
local SCROLL = "Sword Scroll Fragment"
local BOSS_ID = 27
local BOSS_CELL = "r15"
local MAX_STALL_ROUNDS = 5

local Shared = require("lib.shared")
local Class = require("lib.class")
local Pvp = require("lib.pvp")

local here = Pvp.here
local alive = Pvp.alive
local waitAlive = Pvp.waitAlive

local function move(mtcid, cell, x, y)
    return Pvp.move(mtcid, cell, x, y, LABEL)
end

local function total(item)
    bot.inventory.ensureBank()
    return bot.inventory.count(item) + bot.inventory.count(item, "bank")
end

local function complete(trophyQuant, techniqueQuant, scrollQuant)
    return (trophyQuant <= 0 or total(TROPHY) >= trophyQuant)
        and (techniqueQuant <= 0 or total(TECHNIQUE) >= techniqueQuant)
        and (scrollQuant <= 0 or total(SCROLL) >= scrollQuant)
end

local function exitToBattleon()
    for _ = 1, 5 do
        local map = engine.player.map
        if map and map:lower() == "battleon" then return true end
        bot.travelExact("battleon-999999")
        local arrived = true
        local ok = pcall(engine.waitUntil, function()
            return tostring(engine.player.map or ""):lower() == "battleon"
        end, 15000)
        arrived = ok
        if arrived then return true end
        bot.wait(1500)
    end
    return tostring(engine.player.map or ""):lower() == "battleon"
end

local function killBoss()
    local waited = 0
    local target
    while waited < 30000 do
        target = bot.monster(BOSS_ID, BOSS_CELL)
        if target then break end
        if not alive() then waitAlive() end
        waited = waited + bot.wait(500)
    end
    if not target then
        print(LABEL .. ": boss (m" .. BOSS_ID .. ") never appeared in "
            .. BOSS_CELL .. " (here " .. here() .. ")")
        return false
    end
    print(LABEL .. ": boss " .. tostring(target.name)
        .. " hp " .. tostring(target.hp) .. "/" .. tostring(target.hp_max))
    local result = bot.kill(target, { timeout = 180000 })
    print(LABEL .. ": boss fight: " .. tostring(result))
    if result == "player_dead" then
        waitAlive()
        return false
    end
    return result == "killed"
end

-- The scroll fragment detour (r7 -> r10 -> r11 -> back to r6);
-- both kill cells are cleared, any death aborts the round.
local function farmScrollArea()
    if not move(11, "r7", 513, 286) then return false end
    if not move(15, "r10", 832, 347) then return false end
    if not Pvp.killCell(LABEL) then return false end
    if not move(20, "r11", 943, 391) then return false end
    if not Pvp.killCell(LABEL) then return false end
    if not move(21, "r10", 9, 397) then return false end
    if not move(19, "r7", 7, 392) then return false end
    if not move(14, "r6", 482, 483) then return false end
    return true
end

local function gainsSince(start)
    return (total(TROPHY) - start.trophy)
        + (total(TECHNIQUE) - start.technique)
        + (total(SCROLL) - start.scroll)
end

local function round(trophyQuant, techniqueQuant, scrollQuant, soloBoss)
    local start = {
        trophy = total(TROPHY),
        technique = total(TECHNIQUE),
        scroll = total(SCROLL),
    }
    bot.travelExact("dagepvp-999999", "Enter0", "Spawn")
    local entered = pcall(engine.waitUntil, function()
        return tostring(engine.player.map or ""):lower() == MAP
    end, 15000)
    if not entered then
        print(LABEL .. ": " .. MAP .. " did not load")
        return false, 0
    end

    if not move(1, "r2", 475, 269) then return false, gainsSince(start) end
    if not move(4, "r4", 963, 351) then return false, gainsSince(start) end
    if not move(7, "r5", 843, 189) then return false, gainsSince(start) end
    if not move(9, "r6", 937, 389) then return false, gainsSince(start) end

    if scrollQuant > 0 and total(SCROLL) < scrollQuant then
        if not farmScrollArea() then
            exitToBattleon()
            return false, gainsSince(start)
        end
    end

    if complete(trophyQuant, techniqueQuant, scrollQuant) then
        exitToBattleon()
        return true, gainsSince(start)
    end

    if not move(12, "r12", 758, 338) then return false, gainsSince(start) end
    if not soloBoss and not Pvp.killCell(LABEL) then
        exitToBattleon()
        return false, gainsSince(start)
    end
    if not move(23, "r13", 933, 394) then return false, gainsSince(start) end
    if not soloBoss and not Pvp.killCell(LABEL) then
        exitToBattleon()
        return false, gainsSince(start)
    end
    if not move(25, "r14", 846, 181) then return false, gainsSince(start) end
    if not soloBoss and not Pvp.killCell(LABEL) then
        exitToBattleon()
        return false, gainsSince(start)
    end
    if not move(28, BOSS_CELL, 941, 348) then return false, gainsSince(start) end

    local bossStart = {
        trophy = total(TROPHY),
        technique = total(TECHNIQUE),
        scroll = total(SCROLL),
    }
    if not killBoss() then
        exitToBattleon()
        return false, gainsSince(start)
    end
    bot.drop.pickup({ TROPHY, TECHNIQUE, SCROLL })
    -- Wait for the server's reward packet to land in the counts.
    local waited = 0
    while gainsSince(bossStart) <= 0 and alive() and waited < 30000 do
        waited = waited + bot.wait(500)
    end
    print(LABEL .. ": trophies " .. total(TROPHY) .. "/" .. trophyQuant
        .. ", techniques " .. total(TECHNIQUE) .. "/" .. techniqueQuant
        .. ", scrolls " .. total(SCROLL) .. "/" .. scrollQuant)
    exitToBattleon()
    return complete(trophyQuant, techniqueQuant, scrollQuant), gainsSince(start)
end

function M.farm(trophyQuant, techniqueQuant, scrollQuant, opts)
    trophyQuant = math.floor(tonumber(trophyQuant) or 0)
    techniqueQuant = math.floor(tonumber(techniqueQuant) or 0)
    scrollQuant = math.floor(tonumber(scrollQuant) or 0)
    opts = opts or {}
    local soloBoss = opts.soloBoss ~= false
    if complete(trophyQuant, techniqueQuant, scrollQuant) then
        print(LABEL .. ": quotas already held")
        return true
    end
    if Class.useSet then Class.useSet("solo") end
    bot.drop.register({ TROPHY, TECHNIQUE, SCROLL })
    print(LABEL .. ": farming trophies to " .. trophyQuant
        .. ", techniques to " .. techniqueQuant
        .. ", scrolls to " .. scrollQuant)
    local stalls = 0
    while not complete(trophyQuant, techniqueQuant, scrollQuant) do
        local _, gained = round(trophyQuant, techniqueQuant, scrollQuant, soloBoss)
        if gained > 0 then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= MAX_STALL_ROUNDS then
                return false, "no progress in " .. stalls .. " rounds (trophies "
                    .. total(TROPHY) .. "/" .. trophyQuant .. ", techniques "
                    .. total(TECHNIQUE) .. "/" .. techniqueQuant .. ", scrolls "
                    .. total(SCROLL) .. "/" .. scrollQuant .. ")"
            end
        end
    end
    print(LABEL .. ": quotas reached")
    return true
end

function M.main()
    local function inputNum(label, fallback)
        local value = MINERVA.inputs and MINERVA.inputs[label]
        return tonumber(value) or fallback
    end
    local ok, err = M.farm(
        inputNum("Legion Combat Trophy", 400),
        inputNum("Techniques", 50),
        inputNum("Scroll Fragments", 1000))
    if not ok then print(LABEL .. ": " .. tostring(err)) end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
