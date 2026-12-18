--- name: Unfinished Musical Score
--- keywords: darkon, unfinished musical score, musical score, material, the world, elegy of madness, arcana invoker
--- input[Quantity]: number, 300

-- Unfinished Musical Score, ported from
-- Darkon/Materials/UnfinishedMusicalScore.cs
-- (CoreDarkon.UnfinishedMusicalScore). Not a turn-in loop:
-- with the The World chapter complete, the score drops
-- directly off Encore Darkon in theworld. Fights with the
-- equipped class; Encore Darkon wants a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "Unfinished Musical Score"
local DEFAULT_QTY = 300

function M.farm(qty)
    local ok, err = Darkon.unfinishedMusicalScore(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("UnfinishedMusicalScore: already have " .. have .. "/" .. qty)
        return true
    end
    print("UnfinishedMusicalScore: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("UnfinishedMusicalScore: " .. tostring(err))
        return false
    end
    print("UnfinishedMusicalScore: done "
        .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
