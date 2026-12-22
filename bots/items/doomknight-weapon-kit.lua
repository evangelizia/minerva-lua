--- name: DoomKnight Weapon Kit
--- keywords: doomknight weapon kit, doomsquire weapon kit, doomsoldier weapon kit, weapon kit, sdka, doom merge
--- select[Kit]: DoomKnight Weapon Kit, DoomSoldier Weapon Kit, DoomSquire Weapon Kit
--- input[Quantity]: number, 1

-- DoomKnight Weapon Kit farm (quests 2144/2164/2165), the kit
-- tiers Sepulchure's DoomKnight Armor consumes, standalone.
-- The farms themselves live in sepulchures-doomknight-armor
-- (ensureDoomSquireWeaponKit and friends); this runner just
-- picks the tier and quantity. Members only, and the Squire
-- unlock rides a metal upgrade (Hard Core Metals), so a fresh
-- account can stop capped at a daily metal gate and resumes
-- tomorrow from the bag and bank.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "DoomKnightWeaponKit"

local SDKA = require("bots.items.boosted.sepulchures-doomknight-armor")

local function input(name, fallback)
    local value = MINERVA and MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

function M.main()
    local kit = input("Kit", "DoomKnight Weapon Kit")
    local quant = math.floor(tonumber(input("Quantity", "1")) or 1)
    if quant < 1 then quant = 1 end
    local ok, err, capped
    if kit == "DoomSquire Weapon Kit" then
        ok, err, capped = SDKA.ensureDoomSquireWeaponKit(quant)
    elseif kit == "DoomSoldier Weapon Kit" then
        ok, err, capped = SDKA.ensureDoomSoldierWeaponKit(quant)
    else
        ok, err, capped = SDKA.ensureDoomKnightWeaponKit(quant)
    end
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
        return capped == true
    end
    print(LABEL .. ": acquired")
    return true
end

if IS_MAIN then
    M.main()
end

return M
