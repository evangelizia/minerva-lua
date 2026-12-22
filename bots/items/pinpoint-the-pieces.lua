--- name: Pinpoint the Pieces
--- keywords: pinpoint the pieces, pinpoint pieces, pinpoint, necrotic daggers, necrotic broadsword, ominous aura, diabolical aura, sdka
--- select[Pinpoint]: Necrotic Daggers, Necrotic Broadsword
--- input[Quantity]: number, 1

-- Pinpoint the Pieces quests (2181/2183), standalone: hunt 10
-- DoomKnight Armor Pieces in lycan r4 per turn-in. Ported from
-- Evil/SDKA/PinpointthePieces.cs in refs/skua-scripts (the
-- Dagger and Broadsword options).
--
-- Necrotic Daggers pays Ominous Aura, routed to whichever owned
-- necrotic weapon's pinpoint quest applies (Daggers 2181, Mace
-- 2185, Scythe 2184); Necrotic Broadsword pays Diabolical Aura
-- (2183). The farms themselves live in
-- sepulchures-doomknight-armor (pinpointDaggers and
-- pinpointBroadsword); this runner just picks the weapon and
-- quantity. If the necrotic weapon is not owned yet it is built
-- first, so a fresh account can stop capped at a Hard Core
-- Metals daily gate and resumes tomorrow.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "PinpointThePieces"

local SDKA = require("bots.items.boosted.sepulchures-doomknight-armor")

local function input(name, fallback)
    local value = MINERVA and MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

function M.main()
    local pinpoint = input("Pinpoint", "Necrotic Daggers")
    local quant = math.floor(tonumber(input("Quantity", "1")) or 1)
    if quant < 1 then quant = 1 end
    local ok, err, capped
    if pinpoint == "Necrotic Broadsword" then
        ok, err, capped = SDKA.pinpointBroadsword(quant)
    else
        ok, err, capped = SDKA.pinpointDaggers(quant)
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
