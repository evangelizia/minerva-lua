--- name: Deep Trobble Merge
--- keywords: deep trobble, trobble, merge, pirates, higure, dubloon, darkon
--- select[Item]: Higure, Silver Sun Bandana, Silver Sun Pistol, Silver Sun Cutlass, Enchanted Trobble Plunger, Omocha, Tsuika no Omocha
--- input[Quantity]: number, 1

-- Deep Trobble merge shop (2338 in pirates), ported from
-- Other/MergeShops/DeepTrobbleMerge.cs: every row's costs are
-- the eight Darkon materials at 66 each plus Bounty Hunter
-- Dubloons, farmed through bots/farm/materials (the dubloon
-- farm is quest 9394 in dreadspace). Row turn-ins are read
-- from the shop at runtime by lib.merge.
-- Cross-checked live against shop 2338: Higure (79817) takes
-- 66x A Melody, Ancient Remnant, Astravian Medal, Darkon's
-- Receipt, La's Gratitude, Mourning Flower, Suki's Prestige
-- and Unfinished Musical Score, plus 222 Bounty Hunter
-- Dubloons. Higure in turn merges into Empowered Higure
-- (bots/farm/merges/darkon-ultra).

local IS_MAIN = bot.isMain()

local DarkonReceipt = require("bots.farm.materials.darkons-receipt")
local LasGratitude = require("bots.farm.materials.las-gratitude")
local AstravianMedal = require("bots.farm.materials.astravian-medal")
local AMelody = require("bots.farm.materials.a-melody")
local SukisPrestige = require("bots.farm.materials.sukis-prestige")
local AncientRemnant = require("bots.farm.materials.ancient-remnant")
local MourningFlower = require("bots.farm.materials.mourning-flower")
local UnfinishedMusicalScore = require("bots.farm.materials.unfinished-musical-score")
local BountyHunterDubloon = require("bots.farm.materials.bounty-hunter-dubloon")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function darkonFarm(module)
    return function(item, quant)
        if owned(item) >= quant then return true end
        local ok, err = module.farm(quant)
        if not ok then
            print("DeepTrobbleMerge: farming " .. item .. " failed: "
                .. tostring(err))
        end
        return ok
    end
end

local M = require("lib.merge").create({
    label = "Deep Trobble Merge",
    shop = 2338,
    map = "pirates",
    defaultItem = "Higure",
    ingredients = {
        [52927] = { item = "Darkon's Receipt", kind = "farm",
            farm = darkonFarm(DarkonReceipt) },
        [60198] = { item = "La's Gratitude", kind = "farm",
            farm = darkonFarm(LasGratitude) },
        [63032] = { item = "Astravian Medal", kind = "farm",
            farm = darkonFarm(AstravianMedal) },
        [65373] = { item = "A Melody", kind = "farm",
            farm = darkonFarm(AMelody) },
        [69244] = { item = "Suki's Prestige", kind = "farm",
            farm = darkonFarm(SukisPrestige) },
        [69754] = { item = "Ancient Remnant", kind = "farm",
            farm = darkonFarm(AncientRemnant) },
        [70412] = { item = "Mourning Flower", kind = "farm",
            farm = function(item, quant)
                if owned(item) >= quant then return true end
                local ok, err = MourningFlower.farm(quant, 0)
                if not ok then
                    print("DeepTrobbleMerge: farming Mourning Flower failed: "
                        .. tostring(err))
                end
                return ok
            end },
        [70967] = { item = "Unfinished Musical Score", kind = "farm",
            farm = darkonFarm(UnfinishedMusicalScore) },
        [80272] = { item = "Bounty Hunter Dubloon", kind = "farm",
            farm = darkonFarm(BountyHunterDubloon) },
    },
})

if IS_MAIN then
    M.main()
end

return M
