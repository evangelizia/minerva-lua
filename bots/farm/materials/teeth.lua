--- name: Teeth
--- keywords: darkon, teeth, tooth, material, eridani, elegy of madness, arcana invoker
--- input[Quantity]: number, 300

-- Teeth, ported from Darkon/Materials/Teeth.cs (CoreDarkon.Teeth).
-- Quest 7780 in eridani: 28 Tooth off Wolf-Like Creatures and
-- 4 Wisdom Tooth off Creature 15 per round. The Eridani story
-- chapter runs first. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "Teeth"
local DEFAULT_QTY = 300

function M.farm(qty)
    local ok, err = Darkon.teeth(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("Teeth: already have " .. have .. "/" .. qty)
        return true
    end
    print("Teeth: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("Teeth: " .. tostring(err))
        return false
    end
    print("Teeth: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
