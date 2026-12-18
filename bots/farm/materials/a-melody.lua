--- name: A Melody
--- keywords: darkon, a melody, melody, material, astravia judgement, elegy of madness, arcana invoker
--- input[Quantity]: number, 300

-- A Melody, ported from Darkon/Materials/AMelody.cs
-- (CoreDarkon.AMelody). Quest 8396 in astraviajudge: 10 Brass
-- (r3), 10 Sinew (r2) and La's Knight's Favor per round. The
-- Astravia Judgement story chapter runs first. Fights with
-- the equipped class; La wants a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "A Melody"
local DEFAULT_QTY = 300

function M.farm(qty)
    local ok, err = Darkon.aMelody(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("AMelody: already have " .. have .. "/" .. qty)
        return true
    end
    print("AMelody: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("AMelody: " .. tostring(err))
        return false
    end
    print("AMelody: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
