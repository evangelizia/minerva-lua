--- name: Hard Core Metals (Daily)
--- keywords: hard core metals, hardcore metals, daily, arsenic, chromium, rhodium, beryllium, palladium, thorium, mercury, metal, raw ore, stalagbite, balboa, member
--- select[Metal]: Arsenic, Chromium, Rhodium, Beryllium, Palladium, Thorium, Mercury
--- input[Quantity]: number, 1

-- Hard Core Metals daily: quest 2098 pays one chosen metal for 30
-- Raw Ore from Balboa in stalagbite, once a day, members only and
-- only after quest 2090 (the SDKA unlock chain) is complete.
-- Ported from CoreDailies.HardCoreMetals in refs/skua-scripts; the
-- daily loop lives in lib/minecrafting (ensureHardCore), shared
-- with Mine Crafting.
--
-- ensure answers false with a third value of true when the daily
-- is already spent today, so this main reports the partial
-- stockpile as a normal stopping point. Rerunning tomorrow
-- resumes from the bag and bank.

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
    local metal = tostring(input("Metal", "Arsenic"))
    local qty = math.floor(tonumber(input("Quantity", 1)) or 1)
    if qty < 1 then qty = 1 end
    local ok, err, capped = MineCrafting.ensureHardCore(metal, qty)
    if not ok then
        print("Hard Core Metals: " .. tostring(err))
        return capped == true
    end
    print("Hard Core Metals: ready (" .. tostring(metal) .. " "
        .. bot.inventory.count(metal) .. "/" .. qty .. ")")
    return true
end

if IS_MAIN then
    M.main()
end

return M
