--- name: Bright Aura
--- keywords: bright aura, blinding bow, blinding bow of destiny, finding fragments, blod, blinding light of destiny, loyal spirit orb
--- input[Quantity]: number, 10000

-- Bright Aura, bow first: the Blinding Light of Destiny
-- script's shortcut order (bots/items/boosted/
-- blinding-light-of-destiny, M.brightAura). Finding Fragments
-- with the Blinding Bow of Destiny (quest 2174, 10 fragments a
-- turn-in off battleunderb) leads, then the Broadsword and
-- Scythe variants, then Ultimate Weapon Kit Construction
-- (2163), then the plain Light Merge (50 Loyal Spirit Orbs a
-- Bright Aura). The fragment shortcuts need quest 2163
-- completed and the matching Blinding weapon (or the shop
-- token) owned; the bow is equipped for the fragment hunt and
-- held in the bag at turn-in, where the quest requires it.
-- Held fragments are sold first, the way Skua does. Quantity
-- counts the bag only and defaults to the 10,000 stack cap.
-- Fights use the equipped class.

local IS_MAIN = bot.isMain()

local M = {}

local BlindingLight = require("bots.items.boosted.blinding-light-of-destiny")

local ITEM = "Bright Aura"
local DEFAULT_QTY = 10000
local MAX_QTY = 10000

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
    local ok, err, capped = BlindingLight.brightAura(qty)
    if not ok then return false, err, capped end
    return true
end

function M.main()
    local qty = math.floor(tonumber(input("Quantity", DEFAULT_QTY)) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    if qty > MAX_QTY then qty = MAX_QTY end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("BrightAura: already have " .. have .. "/" .. qty)
        return true
    end
    print("BrightAura: " .. have .. "/" .. qty)
    local ok, err, capped = M.farm(qty)
    if not ok then
        print("BrightAura: " .. tostring(err)
            .. (capped and " (capped, rerun tomorrow)" or ""))
        return capped == true
    end
    print("BrightAura: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
