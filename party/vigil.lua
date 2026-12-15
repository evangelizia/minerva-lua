-- Party preparation module for Vigil: make sure every account has a Vigil
-- scroll and that it is in the potion slot.

local VIGIL = "Vigil"
local SHOP_ID = 2320
local SHOP_MAP = "seavoice"

local function is_vigil(item)
    return item and item.name and item.name:lower() == VIGIL:lower()
end

local function in_bag()
    for id, item in pairs(engine.inventory.items) do
        if is_vigil(item) and (item.qty or 0) > 0 then return id end
    end
end

return {
    step = function()
        if is_vigil(engine.inventory.potion) then return "ready" end
        if not in_bag() then
            local shop = bot.shop(SHOP_ID, SHOP_MAP)
            local ok, err = shop:buy(VIGIL, 1)
            if not ok then error("Vigil purchase failed: " .. tostring(err)) end
            local spent = 0
            while not in_bag() do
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
