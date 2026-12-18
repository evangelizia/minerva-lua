--- name: Bandit's Correspondence
--- keywords: darkon, bandit's correspondence, correspondence, material, eridani past, elegy of madness, arcana invoker
--- input[Quantity]: number, 3000

-- Bandit's Correspondence, ported from
-- Darkon/Materials/BanditsCorrespondence.cs
-- (CoreDarkon.BanditsCorrespondence). Quest 8531 in
-- eridanipast: 12 Dogs Confiscated (r3), 12 Bandit Contraband
-- (r9) and the placement-19 Seraphic Sparred per round. The
-- Eridani Past story chapter runs first. Fights with the
-- equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "Bandit's Correspondence"
local DEFAULT_QTY = 3000

function M.farm(qty)
    local ok, err = Darkon.banditsCorrespondence(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("BanditsCorrespondence: already have " .. have .. "/" .. qty)
        return true
    end
    print("BanditsCorrespondence: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("BanditsCorrespondence: " .. tostring(err))
        return false
    end
    print("BanditsCorrespondence: done "
        .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
