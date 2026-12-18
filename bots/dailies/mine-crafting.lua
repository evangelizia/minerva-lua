--- name: Mine Crafting (Daily)
--- keywords: mine crafting, minecrafting, daily, barium, copper, silver, platinum, aluminum, gold, iron, metal, raw ore, stalagbite, balboa
--- select[Metal]: Barium, Copper, Silver, Platinum, Aluminum, Gold, Iron
--- input[Quantity]: number, 1

-- Mine Crafting daily: quest 2091 pays one chosen metal for 30 Raw
-- Ore from Balboa in stalagbite, once a day (the stockpile is what
-- lets Barium of Doom and the Blinding Light crafts be fed across
-- days). Ported from CoreDailies.MineCrafting in refs/skua-scripts;
-- the unlock chain and daily loop live in lib/minecrafting.
--
-- M.ensure(metal, qty) there answers false with a third value of
-- true when the daily is already spent today, so this main reports
-- the partial stockpile as a normal stopping point. Rerunning
-- tomorrow resumes from the bag and bank.

local IS_MAIN = bot.isMain()

local M = {}

local MineCrafting = require("lib.minecrafting")

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

function M.main()
    local metal = tostring(input("Metal", "Barium"))
    local qty = math.floor(tonumber(input("Quantity", 1)) or 1)
    if qty < 1 then qty = 1 end
    local ok, err, capped = MineCrafting.ensure(metal, qty)
    if not ok then
        print("Mine Crafting: " .. tostring(err))
        return capped == true
    end
    print("Mine Crafting: ready (" .. tostring(metal) .. " "
        .. bot.inventory.count(metal) .. "/" .. qty .. ")")
    return true
end

if IS_MAIN then
    M.main()
end

return M
