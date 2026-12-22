--- name: Burning Blade
--- keywords: burning blade, blade, weapon, item, lightcaster, diabolical warlord, lostruinswar

-- Burning Blade, ported from Other/Weapons/BurningBlade.cs: hunt the
-- Diabolical Warlord in lostruinswar (cell r7, Pad Left) until the
-- blade drops. The wiki puts the drop at 1%, so this can take a
-- while; there is no timeout. Skua equips a solo class for the
-- fight; that swap is not ported, as in the other item ports, so
-- bring a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local BLADE = "Burning Blade"
local MAP = "lostruinswar"
local CELL = "r7"
local PAD = "Left"
local MONSTER = "Diabolical Warlord"

function M.main()
    if bot.inventory.owns(BLADE) then
        print("BurningBlade: already owned")
        return true
    end
    print("BurningBlade: hunting " .. MONSTER .. " in " .. MAP
        .. " " .. CELL .. " for the blade")
    local ok, err = Shared.huntInCell(MAP, CELL, PAD, MONSTER, BLADE, 1,
        { timeout = false })
    if not ok then
        print("BurningBlade: hunt failed: " .. tostring(err))
        print("BurningBlade: not acquired")
        return false
    end
    if not bot.inventory.owns(BLADE) then
        if not Shared.waitFor(BLADE, 1, { timeout = 5000 }) then
            print("BurningBlade: the blade did not arrive after the hunt")
            return false
        end
    end
    print("BurningBlade: acquired")
    return true
end

M.getBurningBlade = M.main

if IS_MAIN then
    M.main()
end

return M
