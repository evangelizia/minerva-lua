--- name: Gold Voucher
--- keywords: gold voucher, voucher, gold, alchemy, dragon runestone

-- Buys Gold Vouchers with the gold the account already holds, the way
-- CoreFarms.Voucher does: join the map one is sold in, load that shop and buy
-- what the balance covers. Skua falls back to a gold farm when the balance is
-- short; there is no gold farm here, so a short balance is reported and
-- nothing is bought.
--
-- Reusable from another script:
--
--   local Voucher = require("bots.items.gold-voucher")
--   Voucher.buy("100k", 3)
--
-- Sizes are 500k, 200k, 100k, 25k and 7.5k. The 100k one is what Dragon
-- Runestones are bought with at the Alchemy Academy.

local IS_MAIN = bot.isMain()

local M = {}

-- Shop rows are matched by name, as Skua does: the 25k and 7.5k vouchers share
-- an item id in its own table, so an id would not tell them apart.
local VOUCHERS = {
    ["500k"] = { name = "Gold Voucher 500k", shop = 2036, map = "alchemyacademy", value = 500000 },
    ["200k"] = { name = "Gold Voucher 200k", shop = 2149, map = "titanattack", value = 200000 },
    ["100k"] = { name = "Gold Voucher 100k", shop = 2036, map = "alchemyacademy", value = 100000 },
    ["25k"] = { name = "Gold Voucher 25k", shop = 1597, map = "hydrachallenge", value = 25000 },
    ["7.5k"] = { name = "Gold Voucher 7.5k", shop = 2116, map = "alchemyacademy", value = 7500 },
}

local DEFAULT_SIZE = "100k"
local CHUNK = 10

local function lower(text)
    return tostring(text or ""):lower()
end

-- How many of that voucher the account already carries, in the bag and the
-- bank, so a second run does not buy past the target.
function M.owned(size)
    local voucher = VOUCHERS[tostring(size)]
    if not voucher then return 0 end
    local wanted = lower(voucher.name)
    local total = 0
    for _, row in pairs(engine.inventory.items) do
        if lower(row.name) == wanted then total = total + (row.qty or 0) end
    end
    for _, row in pairs(engine.inventory.bank or {}) do
        if lower(row.name) == wanted then total = total + (row.qty or 0) end
    end
    return total
end

-- Buys up to `qty` of one size. Answers true when the account holds that many
-- afterwards, or false and the reason.
function M.buy(size, qty)
    local voucher = VOUCHERS[tostring(size)]
    if not voucher then
        return false, "unknown voucher size " .. tostring(size)
            .. " (500k, 200k, 100k, 25k, 7.5k)"
    end
    qty = qty or 1
    local need = qty - M.owned(size)
    if need <= 0 then return true end
    local cost = voucher.value * need
    local gold = engine.player.gold or 0
    if gold < cost then
        return false, "needs " .. cost .. " gold for " .. need .. " more, holding " .. gold
    end
    local shop = bot.shop(voucher.shop, voucher.map)
    while need > 0 do
        local chunk = math.min(CHUNK, need)
        local called, bought, err = pcall(function()
            return shop:buy(voucher.name, chunk)
        end)
        if not called then
            return false, voucher.name .. ": shop " .. voucher.shop .. " failed: " .. tostring(bought)
        end
        if not bought then
            return false, voucher.name .. ": " .. tostring(err)
        end
        need = need - chunk
    end
    return true
end

function M.main(size, qty)
    size = size or DEFAULT_SIZE
    qty = qty or 1
    local before = M.owned(size)
    if before >= qty then
        print("Gold Voucher: already holding " .. before .. " of " .. tostring(size))
        return true
    end
    local bought, err = M.buy(size, qty)
    if not bought then
        print("Gold Voucher: " .. tostring(err))
        return false
    end
    print("Gold Voucher: holding " .. M.owned(size) .. " of " .. tostring(size))
    return true
end

if IS_MAIN then
    M.main()
end

return M
