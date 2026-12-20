--- name: Dragonslayer General Class
--- keywords: dragonslayer general, dragon slayer general, class, merge, dragontown, tempest dracolich, enchanted scale, dragon claw

-- Dragonslayer General class unlock through the merge route, ported from
-- Other/Classes/DragonslayerGeneral.cs. Unlocks Dragonslayer if needed,
-- assumes it is rank 10 for quest 5294 (DragonSlayer General Class; the
-- rank-up that force-equips it is commented out in main), turns that quest
-- in for 75 Enchanted Scales, farms 100 Dragon Claws, then merges the class
-- from shop 1286 in dragontown. Skua's class rank boost is not ported.

local IS_MAIN = bot.isMain()

local M = {}
local BASE_CLASS = "Dragonslayer"
local CLASS = "Dragonslayer General"
local MAP = "dragontown"
local SHOP = 1286
local QUEST = 5294
local SCALE = "Enchanted Scale"
local CLAW = "Dragon Claw"
local TEMP_ITEM = "Dracolich Slain"
local MONSTER = "Tempest Dracolich"
local CELL = "r4"
local PAD = "Right"
local SCALE_QTY = 75
local CLAW_QTY = 100
local TEMP_STACK = 120
local TEMP_PER_TURNIN = 12

local Base = require("bots.class.dragonslayer")
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")

local function farmScales(quant)
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        print("Dragonslayer General: quest " .. QUEST .. " did not load: " .. tostring(why))
        return false
    end
    bot.drop.add({ TEMP_ITEM, SCALE })
    local batchesPerTurn = TEMP_STACK // TEMP_PER_TURNIN
    while bot.inventory.count(SCALE) < quant do
        local accepted, acceptErr = q.accept()
        if not accepted then
            print("Dragonslayer General: quest " .. QUEST .. " did not accept: "
                .. tostring(acceptErr))
            return false
        end
        local missing = quant - bot.inventory.count(SCALE)
        local batches = math.min(batchesPerTurn, missing)
        local hunted, huntErr = Shared.huntInCell(MAP, CELL, PAD, MONSTER, TEMP_ITEM,
            batches * TEMP_PER_TURNIN, { timeout = false })
        if not hunted then
            print("Dragonslayer General: Dracolich Slain hunt failed: " .. tostring(huntErr))
            return false
        end
        local before = bot.inventory.count(SCALE)
        local turned, turnErr = q.turnIn(nil, batches)
        if not turned then
            print("Dragonslayer General: quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        if not Shared.waitFor(SCALE, before + batches, { timeout = 5000 }) then
            print("Dragonslayer General: Enchanted Scale did not arrive after the turn-in")
            return false
        end
        print("Dragonslayer General: Enchanted Scale " .. bot.inventory.count(SCALE)
            .. "/" .. quant)
    end
    return true
end

local function farmClaws(quant)
    local missing = quant - bot.inventory.count(CLAW)
    if missing <= 0 then return true end
    bot.drop.add({ CLAW, SCALE })
    print("Dragonslayer General: farming " .. missing .. " Dragon Claw")
    local ok, err = Shared.huntInCell(MAP, CELL, PAD, MONSTER, CLAW, quant,
        { timeout = false })
    if not ok then
        print("Dragonslayer General: Dragon Claw hunt failed: " .. tostring(err))
        return false
    end
    return true
end

local function buyClass()
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, MAP):buy(CLASS)
    end)
    if not called then
        print("Dragonslayer General: shop " .. SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("Dragonslayer General: could not merge the class: " .. tostring(err))
        return false
    end
    local spent = 0
    while not bot.inventory.owns(CLASS) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS) then
        print("Dragonslayer General: the class did not arrive after merging it")
        return false
    end
    return true
end

-- Enchanted Scales for other scripts (Fire Champion's Armor): banked
-- scales are drawn in first, then the 5294 loop tops up to quant.
-- Assumes Dragonslayer rank 10, like main.
function M.ensureScales(quant)
    Shared.withdrawBank(SCALE)
    return farmScales(quant)
end

function M.main()
    if bot.inventory.owns(CLASS) then
        print("Dragonslayer General: already owned")
        return true
    end
    if not bot.inventory.owns(BASE_CLASS) then
        local ok = Base.main()
        if not ok then
            print("Dragonslayer General: could not unlock " .. BASE_CLASS)
            return false
        end
    end
    -- Rank-up force-equips Dragonslayer; commented out, assumes it is
    -- already rank 10 for quest 5294.
    -- if not RankUp.rankUpClass(BASE_CLASS,
    --     { label = "Dragonslayer General" }) then
    --     print("Dragonslayer General: not acquired")
    --     return false
    -- end
    Shared.withdrawBank(SCALE)
    Shared.withdrawBank(CLAW)
    if not farmScales(SCALE_QTY) then
        print("Dragonslayer General: not acquired")
        return false
    end
    if not farmClaws(CLAW_QTY) then
        print("Dragonslayer General: not acquired")
        return false
    end
    if not buyClass() then
        print("Dragonslayer General: not acquired")
        return false
    end
    print("Dragonslayer General: acquired")
    return true
end

if IS_MAIN then
    M.main()
end

return M
