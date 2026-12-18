--- name: La's Gratitude
--- keywords: darkon, la's gratitude, gratitude, material, astravia, elegy of madness, arcana invoker
--- input[Quantity]: number, 300

-- La's Gratitude, ported from Darkon/Materials/LasGratitude.cs
-- (CoreDarkon.LasGratitude). Quest 8001 in astravia: 20 Broken
-- Dog Tags and 5 Intact Dog Tags off Creature 27 per round.
-- The Astravia story chapter runs first. Fights with the
-- equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "La's Gratitude"
local DEFAULT_QTY = 300

function M.farm(qty)
    local ok, err = Darkon.lasGratitude(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("LasGratitude: already have " .. have .. "/" .. qty)
        return true
    end
    print("LasGratitude: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("LasGratitude: " .. tostring(err))
        return false
    end
    print("LasGratitude: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
