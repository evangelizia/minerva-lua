--- name: Archfiend's Favor
--- keywords: archfiend's favor, archfiends favor, favor, nulgath's approval, evilwarnul, nation, material, mats, archfiend
--- input[Quantity]: number, 5000

-- Archfiend's Favor farm, ported from CoreNation.ApprovalAndFavor.
-- Favor and Nulgath's Approval drop together off every monster
-- in evilwarnul r9, so both are registered for pickup and the
-- Approval count climbs along the way; the hunt stops when
-- Favor reaches the quantity. Stacks to 5000. M.farm(qty) is
-- exported so other scripts can farm Favor without the inputs.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "Archfiend's Favor"
local FAVOR = "Archfiend's Favor"
local APPROVAL = "Nulgath's Approval"
local MAX_QTY = 5000
local DEFAULT_QTY = 5000

function M.farm(qty)
    qty = math.floor(tonumber(qty) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    if qty > MAX_QTY then qty = MAX_QTY end
    if Shared.ensureBag(FAVOR, qty) then return true end
    bot.drop.add({ APPROVAL, FAVOR })
    print(LABEL .. ": farming " .. qty .. " " .. FAVOR .. " in evilwarnul"
        .. " (holding " .. bot.inventory.count(FAVOR) .. ", "
        .. bot.inventory.count(APPROVAL) .. " " .. APPROVAL .. ")")
    local ok, err = Shared.huntInCell("evilwarnul", "r9", "Left", nil,
        FAVOR, qty, { timeout = false })
    if not ok then
        return false, "Archfiend's Favor hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(FAVOR) < qty then
        return false, "Archfiend's Favor did not reach " .. qty
    end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    if qty > MAX_QTY then qty = MAX_QTY end
    local have = bot.inventory.count(FAVOR)
    if have >= qty then
        print(LABEL .. ": already have " .. have .. "/" .. qty)
        return true
    end
    print(LABEL .. ": " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end
    print(LABEL .. ": done " .. bot.inventory.count(FAVOR) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
