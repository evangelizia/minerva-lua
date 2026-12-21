--- name: Darkon Ultra Merge
--- keywords: darkon ultra, ultra darkon, merge, empowered higure, higure, insignia, king drago insignia, darkon insignia
--- select[Item]: Empowered Higure
--- input[Quantity]: number, 1

-- Darkon Ultra merge shop (2147 in ultradarkon) for Empowered
-- Higure: 1x Higure through the Deep Trobble merge
-- (bots/farm/merges/deep-trobble), plus 20x King Drago Insignia
-- and 20x Darkon Insignia. Cross-checked live against shop
-- 2147: Empowered Higure (80169) turn-in is exactly those
-- three costs.
--
-- The insignias are not farmed here. They pay 5 per day from
-- the ultra daily quests (8397 Drago, Tyrant of Astravia;
-- 8746 Darkon, the Conductor), and the King Drago and Darkon
-- ultra bosses cannot be killed by bots, so both insignias
-- must already be held; a shortfall stops before the Higure
-- grind with the days remaining, the same gate the forge
-- enhancement script (00-unlock-forge-enchantment) uses.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")
local DeepTrobble = require("bots.farm.merges.deep-trobble")

local HIGURE_ID = 79817
local KING_DRAGO_INSIGNIA_ID = 65375
local KING_DRAGO_INSIGNIA = "King Drago Insignia"
local KING_DRAGO_QUEST = 8397
local DARKON_INSIGNIA_ID = 71219
local DARKON_INSIGNIA = "Darkon Insignia"
local DARKON_QUEST = 8746
local INSIGNIA_PER_DAY = 5
local INSIGNIA_PER_MERGE = 20

local function insigniaHeld(item)
    Shared.withdrawBank(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function insigniaGate(questId)
    return function(item, quant)
        local have = insigniaHeld(item)
        if have >= quant then return true end
        local missing = quant - have
        print("DarkonUltraMerge: x" .. missing .. " \"" .. item
            .. "\" is required (holding " .. have .. "/" .. quant
            .. "); the ultra bosses cannot be killed by bots, so the"
            .. " insignias must already be held. Quest " .. questId
            .. " pays " .. INSIGNIA_PER_DAY .. " a day, about "
            .. math.ceil(missing / INSIGNIA_PER_DAY) .. " more day(s)")
        return false
    end
end

local function prerequisites(item)
    if item:lower() ~= "empowered higure" then return true end
    local ok = true
    for _, insignia in ipairs({
        { name = KING_DRAGO_INSIGNIA, quest = KING_DRAGO_QUEST },
        { name = DARKON_INSIGNIA, quest = DARKON_QUEST },
    }) do
        if insigniaHeld(insignia.name) < INSIGNIA_PER_MERGE then
            insigniaGate(insignia.quest)(insignia.name, INSIGNIA_PER_MERGE)
            ok = false
        end
    end
    return ok
end

local function higureFarm(item, quant)
    Shared.withdrawBank(item)
    return DeepTrobble.buy(item, quant, {}) ~= false
end

local M = require("lib.merge").create({
    label = "Darkon Ultra Merge",
    shop = 2147,
    map = "ultradarkon",
    defaultItem = "Empowered Higure",
    prerequisites = prerequisites,
    ingredients = {
        [HIGURE_ID] = { item = "Higure", kind = "farm", farm = higureFarm },
        [KING_DRAGO_INSIGNIA_ID] = { item = KING_DRAGO_INSIGNIA,
            kind = "farm", farm = insigniaGate(KING_DRAGO_QUEST) },
        [DARKON_INSIGNIA_ID] = { item = DARKON_INSIGNIA,
            kind = "farm", farm = insigniaGate(DARKON_QUEST) },
    },
})

if IS_MAIN then
    M.main()
end

return M
