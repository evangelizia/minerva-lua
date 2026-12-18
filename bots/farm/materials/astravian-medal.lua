--- name: Astravian Medal
--- keywords: darkon, astravian medal, medal, material, astravia castle, elegy of madness, arcana invoker
--- input[Quantity]: number, 300

-- Astravian Medal, ported from Darkon/Materials/AstravianMedal.cs
-- (CoreDarkon.AstravianMedal). Quest 8257 in astraviacastle:
-- 10 Defaced Portraits, 4 Smashed Sculptures and The Sun's
-- Burned Banana per round. The Astravia Castle story chapter
-- runs first. Fights with the equipped class; The Sun wants a
-- solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "Astravian Medal"
local DEFAULT_QTY = 300

function M.farm(qty)
    local ok, err = Darkon.astravianMedal(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("AstravianMedal: already have " .. have .. "/" .. qty)
        return true
    end
    print("AstravianMedal: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("AstravianMedal: " .. tostring(err))
        return false
    end
    print("AstravianMedal: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
