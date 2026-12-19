--- name: Darkon's Receipt
--- keywords: darkon, darkon's receipt, receipt, material, errand, first errand, arcana invoker
--- input[Quantity]: number, 222

-- Darkon's Receipt, ported from Darkon/Materials/DarkonsReceipts.cs
-- (CoreDarkon.FarmReceipt, the First Errand). Quest 7324 turns
-- 22 Bananas from arcangrove into one receipt per round; the
-- receipt is an always-given reward, so no choice is passed.
-- Exported as a module (M.farm) for the Arcana Invoker resource
-- merge.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "Darkon's Receipt"
local DEFAULT_QTY = 222

function M.farm(qty)
    bot.drop.add(ITEM)
    local ok, err = Darkon.farmReceipt(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("DarkonsReceipt: already have " .. have .. "/" .. qty)
        return true
    end
    print("DarkonsReceipt: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("DarkonsReceipt: " .. tostring(err))
        return false
    end
    print("DarkonsReceipt: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
