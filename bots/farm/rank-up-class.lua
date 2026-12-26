--- name: Rank Up Class
--- keywords: rank up class, rank 10, class points, cp, icestormunder, rank farm, equipped class

-- Rank Up Class: equip a class and farm its class points to rank 10
-- (302,500 CP) killing at icestormunder r2, the loop the class acquire
-- scripts used to carry separately (ArchPaladin's Warrior/Healer,
-- Dragonslayer General's Dragonslayer, Void Highlord). Run standalone
-- to rank up the currently equipped class.
--
-- M.rankUpClass(name, opts) is exported for class acquire scripts;
-- opts.label prefixes its log lines (default "Rank Up Class"), so
-- callers keep printing under their own names. Answers true when the
-- class is at rank 10, already or newly reached.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")

local RANK_10_CP = 302500
local RANK_MAP = "icestormunder"
local RANK_CELL = "r2"
local RANK_PAD = "Top"

function M.rankUpClass(name, opts)
    opts = opts or {}
    local label = opts.label or "Rank Up Class"
    Shared.withdrawBank(name)
    if not bot.inventory.owns(name) then
        print(label .. ": " .. name .. " is not owned")
        return false
    end
    if Class.isRank10(name) then
        print(label .. ": " .. name .. " is already rank 10")
        return true
    end
    local equipped, equipErr = Class.equipClass(name)
    if not equipped then
        print(label .. ": " .. tostring(equipErr))
        return false
    end
    if (bot.player.cp or 0) >= RANK_10_CP then
        print(label .. ": " .. name .. " is already rank 10")
        return true
    end
    print(label .. ": ranking " .. name .. " to 10 ("
        .. tostring(bot.player.cp or 0) .. "/" .. RANK_10_CP .. ")")
    local arrived = bot.travel(RANK_MAP, RANK_CELL, RANK_PAD)
    if arrived == false then
        print(label .. ": could not reach " .. RANK_MAP)
        return false
    end
    bot.checkpoint()
    -- Quest accounts fight alongside while the session is open, so the
    -- whole party ranks up together instead of only the host.
    local session = bot.party.fightStart()
    local nextReport = ((bot.player.cp or 0) // 25000 + 1) * 25000
    while (bot.player.cp or 0) < RANK_10_CP do
        local cp = bot.player.cp or 0
        if cp >= nextReport then
            print(label .. ": " .. name .. " " .. cp .. "/" .. RANK_10_CP)
            nextReport = nextReport + 25000
        end
        if not bot.inArea(RANK_MAP) or bot.cell() ~= RANK_CELL then
            bot.travel(RANK_MAP, RANK_CELL, RANK_PAD)
            bot.checkpoint()
        end
        local result = bot.kill(function() return true end,
            { timeout = 120000 })
        if result ~= "killed" then bot.wait(500) end
    end
    bot.party.fightFinish(session)
    bot.checkpoint(nil)
    print(label .. ": " .. name .. " reached rank 10")
    return true
end

M.farm = M.rankUpClass

function M.main()
    local name = bot.player.class
    if name == nil or name == "" or not bot.inventory.owns(name) then
        -- bot.player.class can name another player's class (or nothing)
        -- when the engine has not established ours yet; a class we do
        -- not own cannot be the one worn, so fall back to the worn
        -- class item in our own inventory.
        local wornName = Class.wornClassName()
        if wornName ~= nil then
            name = wornName
        end
    end
    if name == nil or name == "" then
        print("Rank Up Class: no class equipped")
        return false
    end
    return M.rankUpClass(name)
end

if IS_MAIN then
    M.main()
end

return M
