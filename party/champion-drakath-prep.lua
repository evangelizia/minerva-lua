-- Party preparation for Champion Drakath: stock both potions from the
-- embersea shop, drink a Potent Guard pre-buff (15% less damage taken
-- for 15 seconds), then leave the Health Potion slotted for the
-- sustain rules. Runs per account inside the party phase, so every
-- member drinks the pre-buff before the pull.

local HEALTH_ID = 1749
local GUARD_ID = 11721
local SHOP_ID = 1100
local SHOP_MAP = "embersea"
local MIN_STOCK = 25

local function slottedId()
    local slotted = engine.inventory.potion
    return slotted and slotted.item_id or nil
end

local function stock(id)
    local count = bot.inventory.count(id)
    if count >= MIN_STOCK then return end
    local shop = bot.shop(SHOP_ID, SHOP_MAP)
    local ok, err = shop:buyId(id, MIN_STOCK - count)
    if not ok then
        error("potion purchase failed for item " .. id .. ": "
            .. tostring(err))
    end
    local spent = 0
    while bot.inventory.count(id) < MIN_STOCK do
        if spent >= 10000 then
            error("potion " .. id .. " did not arrive in the bag")
        end
        spent = spent + engine.wait(100)
    end
end

local function slotOnly(id)
    if slottedId() == id then return end
    -- Slotting answers "wait" and never uses the potion; wait out the
    -- client's 5 s slot lockdown so the next drink can go through.
    bot.combat.potion(id)
    engine.wait(5200)
end

local function drinkSlotted()
    local deadline = engine.now() + 8000
    local result
    while true do
        local ok, value = pcall(bot.combat.potion)
        result = ok and value or tostring(value)
        if result ~= "wait" or engine.now() >= deadline then break end
        engine.wait(100)
    end
    if result ~= "sent" then
        error("guard potion could not be drunk: " .. tostring(result))
    end
end

return {
    step = function()
        stock(GUARD_ID)
        stock(HEALTH_ID)
        slotOnly(GUARD_ID)
        drinkSlotted()
        slotOnly(HEALTH_ID)
        return "ready"
    end,
}
