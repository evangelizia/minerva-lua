--- name: Ancient Remnant
--- keywords: darkon, ancient remnant, remnant, material, first observatory, elegy of madness, arcana invoker
--- input[Quantity]: number, 300

-- Ancient Remnant, ported from Darkon/Materials/AncientRemnant.cs
-- (CoreDarkon.AncientRemnant). Reruns quest 8641 in the First
-- Observatory: 6 Creature Samples (r7), 12 Turret Pieces (r6)
-- and Alprecha Observed off Empress' Finger per round. The
-- First Observatory story chapter runs first. Fights with the
-- equipped class; Empress' Finger wants a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "Ancient Remnant"
local DEFAULT_QTY = 300

function M.farm(qty)
    local ok, err = Darkon.ancientRemnant(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("AncientRemnant: already have " .. have .. "/" .. qty)
        return true
    end
    print("AncientRemnant: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("AncientRemnant: " .. tostring(err))
        return false
    end
    print("AncientRemnant: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
