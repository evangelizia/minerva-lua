--- name: Necrotic Blade of Doom
--- keywords: necrotic blade of doom, nbod, nsod, necrotic, blade, doom, void essentia, flibbitiestgibbet, shadowfall, sdka
--- select[Pre Farm]: No, Yes
--- select[Get SDKA first]: Yes, No

-- Necrotic Blade of Doom, ported from Evil/NSoD/1NecroticBladeOfDoom.cs:
-- get the Necrotic Sword of Doom first, then 750 Void Auras, a Void
-- Essentia off Flibbitiestgibbet (a very tough monster: bring an army
-- or a strong solo class), and the buy at the Shadowfall shop (793)
-- that spends the sword plus those pieces. The buy-back reminder is
-- in the main module. The chain itself lives in
-- bots/items/boosted/necrotic-sword-of-doom (M.getNBOD).

local IS_MAIN = bot.isMain()

local M = {}

local NSOD = require("bots.items.boosted.necrotic-sword-of-doom")

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

function M.main()
    local ok, err, capped = NSOD.getNBOD({
        preFarm = input("Pre Farm", "No") == "Yes",
        getSDKA = input("Get SDKA first", "Yes") == "Yes",
    })
    if not ok then
        print("NecroticBladeOfDoom: " .. tostring(err))
        print("NecroticBladeOfDoom: not acquired")
        return capped == true
    end
    return true
end

M.getNBOD = NSOD.getNBOD

if IS_MAIN then
    M.main()
end

return M
