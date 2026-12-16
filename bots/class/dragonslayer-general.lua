--- name: Dragonslayer General Class
--- keywords: dragonslayer general, dragon slayer general, class, merge, dragontown, tempest dracolich, enchanted scale, dragon claw

-- Dragonslayer General class unlock through the merge route, ported from
-- Other/Classes/DragonslayerGeneral.cs. Unlocks Dragonslayer if needed, brings
-- it to rank 10 for quest 5294 (DragonSlayer General Class), turns that quest
-- in for 75 Enchanted Scales, farms 100 Dragon Claws, then merges the class
-- from shop 1286 in dragontown. Equips Dragonslayer while ranking it; Skua's
-- class rank boost is not ported.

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
local RANK_10 = 302500
local TEMP_STACK = 120
local TEMP_PER_TURNIN = 12
local RANK_MAP = "icestormunder"
local RANK_CELL = "r2"
local RANK_PAD = "Top"

local Base = require("bots.class.dragonslayer")
local Shared = require("lib.shared")

local function sameName(a, b)
    return a ~= nil and b ~= nil and tostring(a):lower() == tostring(b):lower()
end

local function waitForBaseClass()
    local spent = 0
    while not sameName(bot.player.class, BASE_CLASS) do
        if spent >= 10000 then return false end
        spent = spent + bot.wait(250)
    end
    return true
end

local function equipBaseClass()
    if sameName(bot.player.class, BASE_CLASS) then return true end
    local ok, err = pcall(bot.inventory.equip, BASE_CLASS)
    if not ok then
        print("Dragonslayer General: could not equip " .. BASE_CLASS .. ": " .. tostring(err))
        return false
    end
    if not waitForBaseClass() then
        print("Dragonslayer General: " .. BASE_CLASS .. " did not become the equipped class")
        return false
    end
    return true
end

local function rankUpBase()
    if not bot.inventory.owns(BASE_CLASS) then
        print("Dragonslayer General: " .. BASE_CLASS .. " is not owned")
        return false
    end
    if not equipBaseClass() then return false end
    if (bot.player.cp or 0) >= RANK_10 then
        print("Dragonslayer General: " .. BASE_CLASS .. " is already rank 10")
        return true
    end
    print("Dragonslayer General: ranking " .. BASE_CLASS .. " to 10 ("
        .. tostring(bot.player.cp or 0) .. "/" .. RANK_10 .. ")")
    local arrived = bot.travel(RANK_MAP, RANK_CELL, RANK_PAD)
    if arrived == false then
        print("Dragonslayer General: could not reach " .. RANK_MAP)
        return false
    end
    bot.checkpoint()
    local nextReport = ((bot.player.cp or 0) // 25000 + 1) * 25000
    while (bot.player.cp or 0) < RANK_10 do
        local cp = bot.player.cp or 0
        if cp >= nextReport then
            print("Dragonslayer General: " .. BASE_CLASS .. " " .. cp .. "/" .. RANK_10)
            nextReport = nextReport + 25000
        end
        if not bot.inArea(RANK_MAP) or bot.cell() ~= RANK_CELL then
            bot.travel(RANK_MAP, RANK_CELL, RANK_PAD)
            bot.checkpoint()
        end
        local result = bot.kill(function() return true end, { timeout = 120000 })
        if result ~= "killed" then bot.wait(500) end
    end
    bot.checkpoint(nil)
    print("Dragonslayer General: " .. BASE_CLASS .. " reached rank 10")
    return true
end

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
            batches * TEMP_PER_TURNIN)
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
    local ok, err = Shared.huntInCell(MAP, CELL, PAD, MONSTER, CLAW, quant)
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
    if not rankUpBase() then
        print("Dragonslayer General: not acquired")
        return false
    end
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
