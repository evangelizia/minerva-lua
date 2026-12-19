--- name: Spirit Orb
--- keywords: spirit orb, spirit orbs, blod, blinding light of destiny, soul searching, mine crafting, battleunderb, bone dust, undead essence
--- input[Quantity]: number, 65000

-- Spirit Orb, ported from Good/BLoD/SpiritOrbs.cs (CoreBLOD.SpiritOrb
-- in refs/skua-scripts). The farm itself is the 2082/2083 turn-in
-- loop in lib/minecrafting (Skeleton Warriors in battleunderb),
-- which replaces Skua's SoulSearching boss loop here as in the
-- other ports; the Blinding Light of Destiny script keeps its
-- Finding Fragments shortcut internally. Quantity follows the
-- 65000 cap Skua puts on a single farm call, and counts the bag
-- only. Quests 2082/2083 must be available to accept; fights use
-- the equipped class.

local IS_MAIN = bot.isMain()

local M = {}

local MineCrafting = require("lib.minecrafting")

local ITEM = "Spirit Orb"
local DEFAULT_QTY = 65000
local MAX_QTY = 65000

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

function M.farm(qty)
    qty = math.floor(tonumber(qty) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    if qty > MAX_QTY then qty = MAX_QTY end
    local ok, err = MineCrafting.farmSpiritOrbs(qty)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(input("Quantity", DEFAULT_QTY)) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    if qty > MAX_QTY then qty = MAX_QTY end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("SpiritOrb: already have " .. have .. "/" .. qty)
        return true
    end
    print("SpiritOrb: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("SpiritOrb: " .. tostring(err))
        return false
    end
    print("SpiritOrb: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
