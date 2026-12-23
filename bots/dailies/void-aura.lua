--- name: Void Aura (Daily)
--- keywords: void aura, daily, 4432, 4438, 4439, retrieve void auras, gathering unstable essences, commanding shadow essences, nsod
--- select[Methods]: All available, Best available

-- Void Aura (Daily): one turn-in of each available Void Aura method
-- per run, stockpiling Void Aura across days the way the Elders'
-- Blood daily does. The methods are the three turn-in quests behind
-- bots/farm/void-aura (its farm loop targets a total; this script
-- targets a single turn-in per method instead): Commanding Shadow
-- Essences (4439, needs Sepulchure's DoomKnight Armor), Gathering
-- Unstable Essences (4438, members, Evil rank 10), and Retrieve
-- Void Auras (4432, Evil rank 10). Each turn-in pays a random
-- 5-7 Void Aura, so a method counts as done once the bag gains 5.
-- "Best available" runs only the smart pick (Commanding, else
-- Gathering, else Retrieve); "All available" runs every method the
-- account can use, for roughly triple the daily gain.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "Void Aura (Daily)"
local VOID_AURA = "Void Aura"
local DOOM_KNIGHT_ARMOR = 14474
local ONE_TURNIN = 5

local Shared = require("lib.shared")
local VoidAura = require("bots.farm.void-aura")

local function auras()
    return bot.inventory.count(VOID_AURA)
end

local function oneTurnIn(label, method)
    local before = auras()
    local ok, err = method(before + ONE_TURNIN)
    if not ok then
        print(LABEL .. ": " .. label .. " skipped/failed: " .. tostring(err))
        return false
    end
    print(LABEL .. ": " .. label .. " +" .. (auras() - before)
        .. " Void Aura (holding " .. auras() .. ")")
    return true
end

local function bestMethod()
    if bot.inventory.owns(DOOM_KNIGHT_ARMOR) then
        return { label = "Commanding Shadow Essences", run = VoidAura.commanding }
    end
    if engine.player.upgraded then
        return { label = "Gathering Unstable Essences", run = VoidAura.gathering }
    end
    return { label = "Retrieve Void Auras", run = VoidAura.retrieve }
end

function M.main()
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(VOID_AURA, "bank")
    if stored > 0 then
        print(LABEL .. ": withdrawing " .. stored .. " from the bank")
        Shared.withdrawBank(VOID_AURA)
    end
    local before = auras()
    local mode = MINERVA.inputs and MINERVA.inputs["Methods"] or "All available"
    if mode == "Best available" then
        local method = bestMethod()
        oneTurnIn(method.label, method.run)
    else
        if bot.inventory.owns(DOOM_KNIGHT_ARMOR) then
            oneTurnIn("Commanding Shadow Essences", VoidAura.commanding)
        end
        if engine.player.upgraded then
            oneTurnIn("Gathering Unstable Essences", VoidAura.gathering)
        end
        oneTurnIn("Retrieve Void Auras", VoidAura.retrieve)
    end
    local gained = auras() - before
    print(LABEL .. ": +" .. gained .. " Void Aura today (holding "
        .. auras() .. ")")
    return gained > 0
end

if IS_MAIN then
    M.main()
end

return M
