--- name: Dark Spirit Orb
--- keywords: dark spirit orb, dark spirit orbs, dso, sdka, sepulchure's doomknight armor, a penny for your foughts, penny, doomcoin, doom merge, dark energy
--- select[Dark Spirit Orb Quest]: A Penny for Your Foughts, Dark Spirit Orbs
--- input[Quantity]: number, 10500

-- Dark Spirit Orb, ported from Evil/SDKA/DarkSpiritOrbs.cs and
-- APennyforyourFoughts.cs (CoreSDKA.FarmDSO in refs/skua-scripts).
-- The farm itself lives in lib/sdka, shared with Sepulchure's
-- DoomKnight Armor: A Penny for Your Foughts (2089, DoomCoin off
-- Shelleton in maul) or Dark Spirit Orbs (2065, Dark Energy turned
-- into orbs at the Doom Merge). The select defaults to Penny,
-- matching the armor script. No Hard Core Metals unlock runs
-- first, so quests 2089/2065 must be available to accept; counts
-- are bag only, and fights use the equipped class.

local IS_MAIN = bot.isMain()

local M = {}

local SDKA = require("lib.sdka")

local ITEM = "Dark Spirit Orb"
local DEFAULT_QTY = 10500

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

function M.farm(qty, method)
    qty = math.floor(tonumber(qty) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local ok, err = SDKA.farmDSO(qty, method)
    if not ok then return false, err end
    return true
end

function M.main()
    local method = input("Dark Spirit Orb Quest",
        "A Penny for Your Foughts")
    local qty = math.floor(tonumber(input("Quantity", DEFAULT_QTY)) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("DarkSpiritOrb: already have " .. have .. "/" .. qty)
        return true
    end
    print("DarkSpiritOrb: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty,
        method == "Dark Spirit Orbs" and "dark" or "penny")
    if not ok then
        print("DarkSpiritOrb: " .. tostring(err))
        return false
    end
    print("DarkSpiritOrb: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
