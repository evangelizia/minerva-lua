--- name: Suki's Prestige
--- keywords: darkon, suki's prestige, prestige, material, astravia past, elegy of madness, arcana invoker
--- input[Quantity]: number, 300

-- Suki's Prestige, ported from Darkon/Materials/SukisPrestige.cs
-- (CoreDarkon.SukisPrestiege). Quest 8602 in astraviapast:
-- rematches against Regulus, Titania and Aurola plus 8
-- Soldiers Trained per round. The whole Elegy of Madness saga
-- runs first, as in CoreDarkon. Fights with the equipped
-- class; the rematch bosses want a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "Suki's Prestige"
local DEFAULT_QTY = 300

function M.farm(qty)
    local ok, err = Darkon.sukisPrestige(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("SukisPrestige: already have " .. have .. "/" .. qty)
        return true
    end
    print("SukisPrestige: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("SukisPrestige: " .. tostring(err))
        return false
    end
    print("SukisPrestige: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
