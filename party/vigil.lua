-- Party preparation module for Vigil: make sure every account has a Vigil
-- scroll stack of at least 20 and that Vigil is in the potion slot.

local VIGIL = "Vigil"
local SHOP_ID = 2320
local SHOP_MAP = "seavoice"
local MIN_STOCK = 20

local function is_vigil(item)
    return item and item.name and item.name:lower() == VIGIL:lower()
end

local function in_bag()
    local count = 0
    for _, item in pairs(engine.inventory.items) do
        if is_vigil(item) then count = count + (item.qty or 0) end
    end
    return count
end

return {
    step = function()
        local count = in_bag()
        if count < MIN_STOCK then
            local shop = bot.shop(SHOP_ID, SHOP_MAP)
            local ok, err = shop:buy(VIGIL, MIN_STOCK - count)
            if not ok then error("Vigil purchase failed: " .. tostring(err)) end
            local spent = 0
            while in_bag() < MIN_STOCK do
                if spent >= 10000 then error("Vigil did not arrive in the bag") end
                spent = spent + engine.wait(100)
            end
        end
        if is_vigil(engine.inventory.potion) then return "ready" end
        local result = bot.combat.potion(VIGIL)
        if result == "wait" or result == "sent" or result == "cooldown" then
            return "ready"
        end
        error("Vigil could not be slotted: " .. tostring(result))
    end,
}
