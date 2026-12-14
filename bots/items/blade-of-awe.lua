--- name: Blade of Awe
--- keywords: blade of awe, boa, awe, weapon, item

-- Blade of Awe, the way Good/GearOfAwe/BladeOfAwe.cs does it through
-- Farm.BladeofAweREP(6, true): run the five-part unlock chain, farm the Blade
-- of Awe reputation to rank 6, then buy the blade from the Awe shop. The chain
-- and the rep loop live in bots/rep/blade-of-awe.lua.

local IS_MAIN = bot.isMain()
local BoA = require("bots.rep.blade-of-awe")

local M = {}

local BLADE = 17585
local SHOP = 631
local SHOP_MAP = "museum"
local REP_RANK = 6

local function owns(item_id)
    if engine.inventory.items[item_id] then return true end
    for _, row in pairs(engine.inventory.equipped or {}) do
        if row.item_id == item_id then return true end
    end
    bot.inventory.bankLoad()
    return engine.inventory.bank[item_id] ~= nil
end

function M.main()
    if owns(BLADE) then
        print("Blade of Awe: already owned")
        return true
    end
    BoA.unlock()
    if not BoA.main(REP_RANK) then
        print("Blade of Awe: reputation did not reach rank " .. REP_RANK .. ", not buying")
        return false
    end
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, SHOP_MAP):buyId(BLADE)
    end)
    if not called then
        print("Blade of Awe: shop " .. SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("Blade of Awe: could not buy: " .. tostring(err))
        return false
    end
    print("Blade of Awe: bought")
    return true
end

if IS_MAIN then
    M.main()
end

return M
