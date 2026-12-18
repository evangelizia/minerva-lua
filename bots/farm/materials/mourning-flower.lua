--- name: Mourning Flower
--- keywords: darkon, mourning flower, flower, material, genesis garden, elegy of madness, arcana invoker, jus divinum scale
--- input[Quantity]: number, 1000

-- Mourning Flower, ported from Darkon/Materials/MourningFlower.cs
-- (CoreDarkon.WheelofFortune). Quest 8688 in the Genesis
-- Garden turns 7 Beast Subjects, 7 Humanoid Subjects and 7
-- Replacement Parts into one Mourning Flower and one Jus
-- Divinum Scale per round; the Quantity input targets both
-- outputs, and M.farm(flowerQty, scaleQty) may pass 0 for
-- either (the Arcana merge farms flowers only). The Genesis
-- Garden story chapter runs first. Fights with the equipped
-- class; Ancient Mecha wants a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "Mourning Flower"
local DEFAULT_QTY = 1000

function M.farm(flowerQty, scaleQty)
    local ok, err = Darkon.wheelOfFortune(flowerQty or DEFAULT_QTY,
        scaleQty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("MourningFlower: already have " .. have .. "/" .. qty)
        return true
    end
    print("MourningFlower: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty, qty)
    if not ok then
        print("MourningFlower: " .. tostring(err))
        return false
    end
    print("MourningFlower: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
