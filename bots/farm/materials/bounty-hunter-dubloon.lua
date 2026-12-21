--- name: Bounty Hunter Dubloon
--- keywords: bounty hunter dubloon, dubloon, material, very trobblesome, dreadspace, deep trobble, higure
--- input[Quantity]: number, 222

-- Bounty Hunter Dubloon, ported from the Bounty Hunter Dubloon
-- case in Other/MergeShops/DeepTrobbleMerge.cs. Quest 9394 (Very
-- Trobblesome) turns one Trobble Captured off Troblor in
-- dreadspace (monster placement 48) into three dubloons per
-- round; the dubloon is an always-given reward, so no choice is
-- passed. Exported as a module (M.farm) for the Deep Trobble
-- merge.

local IS_MAIN = bot.isMain()

local M = {}
local Darkon = require("lib.darkon")

local ITEM = "Bounty Hunter Dubloon"
local DEFAULT_QTY = 222

function M.farm(qty)
    bot.drop.add(ITEM)
    local ok, err = Darkon.farmDubloon(qty or DEFAULT_QTY)
    if not ok then return false, err end
    return true
end

function M.main()
    local qty = math.floor(tonumber(MINERVA.inputs["Quantity"]) or DEFAULT_QTY)
    if qty < 1 then qty = 1 end
    local have = bot.inventory.count(ITEM)
    if have >= qty then
        print("BountyHunterDubloon: already have " .. have .. "/" .. qty)
        return true
    end
    print("BountyHunterDubloon: " .. have .. "/" .. qty)
    local ok, err = M.farm(qty)
    if not ok then
        print("BountyHunterDubloon: " .. tostring(err))
        return false
    end
    print("BountyHunterDubloon: done " .. bot.inventory.count(ITEM) .. "/" .. qty)
    return true
end

if IS_MAIN then
    M.main()
end

return M
