--- name: Kathool Adept Class
--- keywords: kathool adept, class, callofkathool, bottom feeder, adeptus kathooli, somnia, fishing
--- input[Solo Class]: string,
--- input[Farm Class]: string,

-- Kathool Adept class unlock, ported from Other/Classes/KathoolAdept.cs.
-- Requires level 80 and the Voice in the Sea saga (Age of Ruin through
-- chapter 9). The Call of Kathool gate opens two ways: Bottom Feeder
-- (10918), which needs the eight prerequisite armors in the bag, Somnia
-- and Fishing rank 10, the Johnnyfish, and 75 Kultist's Morsels; or the
-- Adeptus Kathooli shortcut (10919) when that armor is already owned.
-- The class itself is the reward of Mad Morsel (10920) in callofkathool.
--
-- Reused instead of reimplemented: leveling (bots/farm/leveling), Age of
-- Ruin through chapter 9 (bots/story/age-of-ruin), Somnia and Fishing
-- rank farms (bots/rep), and the seven prerequisite merges
-- (bots/farm/merges). The required armors are bought in Skua's order:
-- DeepWater Drow consumes an Ashray Elf Warden, so the Warden is bought
-- after it, and the Glaucus pieces are bought before the Sage that turns
-- them in.
--
-- Not ported, matching the other class ports: Skua's EquipClass(Solo/
-- Farm) configured slots, boosts and GearStore/enhance handling, and the
-- final RankUpClass. Set the Solo/Farm Class inputs to equip a named
-- class for those hunts; left blank, the equipped class fights, so bring
-- a solo-capable class for Mad Morsel and Kathool.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local Class = require("lib.class")
local Abyssal = require("bots.farm.merges.abyssal-zone")
local AgeOfRuin = require("bots.story.age-of-ruin.00-age-of-ruin")
local Fishing = require("bots.rep.fishing")
local Leveling = require("bots.farm.leveling")
local Midnight = require("bots.farm.merges.midnight-zone")
local SeaVoiceMerge = require("bots.farm.merges.seavoice-merge")
local Seaview = require("bots.farm.merges.seaview-souvenirs")
local Somnia = require("bots.rep.somnia")
local Trench = require("bots.farm.merges.trench-observe")
local Twilight = require("bots.farm.merges.twilight-zone")
local Undine = require("bots.farm.merges.undine-commissary")

local CLASS_ITEM = 104429
local JOHNNYFISH = 104533
local MORSEL = 104532
local ADEPTUS = 78153
local LEVEL = 80

local REQUIRED_ARMORS = {
    "Kathool Acolyte",
    "Ashray Elf Warden",
    "Midnight Glaucus Sage",
    "DeepWater Drow",
    "Ashray Villager",
    "Evacuation Protocol Suit",
    "Undine Defence Director",
    "Elven Heritage Guardian",
}

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function inBag(item, qty)
    return bot.inventory.count(item) >= (qty or 1)
end

-- An armor owned in the bank is drawn into the bag before counting: the
-- BottomFeeder turn-in spends from the bag.
local function ensureInBag(item)
    if inBag(item) then return true end
    Shared.withdrawBank(item)
    return inBag(item)
end

local function equipRole(inputName)
    local name = input(inputName, "")
    if name == "" then return true end
    local ok, err = Class.equipClass(name)
    if not ok then print("Kathool Adept: " .. tostring(err)) end
    return ok
end

local function buyArmor(name, merge)
    if ensureInBag(name) then return true end
    if not merge.buy(name, 1) then
        print("Kathool Adept: could not obtain " .. name)
        return false
    end
    if not ensureInBag(name) then
        print("Kathool Adept: " .. name .. " is owned but not in the bag")
        return false
    end
    return true
end

local function farmRequiredArmors()
    if not buyArmor("Ashray Villager", Seaview) then return false end
    if not buyArmor("Undine Defence Director", Undine) then return false end
    if not buyArmor("Evacuation Protocol Suit", Twilight) then return false end
    if not buyArmor("Elven Heritage Guardian", Midnight) then return false end
    -- DeepWater Drow consumes one Warden; buy the Warden retained for
    -- BottomFeeder only after the Drow.
    if not buyArmor("DeepWater Drow", Trench) then return false end
    if not buyArmor("Ashray Elf Warden", Abyssal) then return false end
    -- Buy the Sage's prerequisites first so their merges do not consume
    -- materials reserved for the Sage.
    if not ensureInBag("Midnight Glaucus Sage") then
        if not ensureInBag("Midnight Glaucus Mystic") then
            if not SeaVoiceMerge.buy("Glaucus Sage", 1) then
                print("Kathool Adept: could not obtain Glaucus Sage")
                return false
            end
            if not SeaVoiceMerge.buy("Midnight Glaucus Mystic", 1) then
                print("Kathool Adept: could not obtain Midnight Glaucus Mystic")
                return false
            end
        end
        if not SeaVoiceMerge.buy("Midnight Glaucus Sage", 1) then
            print("Kathool Adept: could not obtain Midnight Glaucus Sage")
            return false
        end
    end
    if not ensureInBag("Kathool Acolyte") then
        if not equipRole("Solo Class") then return false end
        local ok, err = Shared.huntMonster("deepchaos", "Kathool",
            "Kathool Acolyte", 1, { timeout = false })
        if not ok then
            print("Kathool Adept: hunt for Kathool Acolyte failed: "
                .. tostring(err))
            return false
        end
    end
    return true
end

local function bottomFeeder()
    if not farmRequiredArmors() then return false end
    for _, armor in ipairs(REQUIRED_ARMORS) do
        if not inBag(armor) then
            print("Kathool Adept: Required armor is missing from inventory: "
                .. armor)
            return false
        end
    end
    if not Somnia.main(10) or bot.faction("Somnia").rank < 10 then
        print("Kathool Adept: Bottom Feeder requires rank 10 Somnia")
        return false
    end
    if not Fishing.main(10) or bot.faction("Fishing").rank < 10 then
        print("Kathool Adept: Johnnyfish requires rank 10 Fishing")
        return false
    end
    if not ensureInBag(JOHNNYFISH) then
        local before = bot.inventory.count(JOHNNYFISH)
        local called, bought, err = pcall(function()
            return bot.shop(363, "greenguardwest"):buyId(JOHNNYFISH, 1)
        end)
        if not called then
            print("Kathool Adept: shop 363 failed: " .. tostring(bought))
            return false
        end
        if not bought then
            print("Kathool Adept: could not buy Johnnyfish: " .. tostring(err))
            return false
        end
        if not Shared.waitFor(JOHNNYFISH, before + 1, { timeout = 5000 }) then
            print("Kathool Adept: Johnnyfish did not arrive after buying it")
            return false
        end
    end
    if bot.travel("callofkathool") == false then
        print("Kathool Adept: could not join callofkathool")
        return false
    end
    local ok, err = Class.runQuest(10918, {
        { run = function() return equipRole("Farm Class") end },
        { map = "callofkathool", monster = "Kathool Kultist",
            item = "Kultist's Morsel", qty = 75 },
        { run = function()
            if inBag(MORSEL, 75) then return true end
            print("Kathool Adept: Bottom Feeder requires 75 Kultist morsels in inventory")
            return false
        end },
    }, { skipCompleted = false, waitChain = false, register_rewards = true })
    if not ok then
        print("Kathool Adept: " .. tostring(err))
        return false
    end
    return true
end

local function runLockedQuest(id, steps, opts)
    opts = opts or {}
    if opts.skipCompleted == nil then opts.skipCompleted = false end
    if opts.waitChain == nil then opts.waitChain = false end
    if opts.register_rewards == nil then opts.register_rewards = true end
    local ok, err = Class.runQuest(id, steps, opts)
    if not ok then print("Kathool Adept: " .. tostring(err)) end
    return ok
end

local function notAcquired()
    print("Kathool Adept: not acquired")
    return false
end

function M.main()
    if bot.inventory.owns(CLASS_ITEM) then
        print("Kathool Adept: already owned")
        return true
    end
    if not Leveling.main(LEVEL) then return notAcquired() end

    local called, result = pcall(function()
        return AgeOfRuin.main({ through = 9 })
    end)
    if not called or result == false then
        print("Kathool Adept: Age of Ruin through Sea Voice did not complete: "
            .. tostring(result))
        return notAcquired()
    end
    if not bot.quest(9348).isCompleted() then
        print("Kathool Adept: Voice in the Sea saga completion was not confirmed. Class quests will not start")
        return notAcquired()
    end

    bot.drop.add(CLASS_ITEM)
    bot.drop.add(MORSEL)
    bot.drop.add(JOHNNYFISH)
    if bot.travel("callofkathool") == false then
        print("Kathool Adept: could not join callofkathool")
        return notAcquired()
    end

    -- Both unlock quests advance slot 657 to the same value.
    if not bot.quest(10920).isUnlocked() then
        if bot.inventory.owns(ADEPTUS) then
            Shared.withdrawBank(ADEPTUS)
            print("Kathool Adept: Using the owned Adeptus Kathooli shortcut")
            if not runLockedQuest(10919, {}) then return notAcquired() end
        else
            if not bottomFeeder() then return notAcquired() end
        end
        if not bot.quest(10920).isUnlocked() then
            print("Kathool Adept: Call of Kathool is still locked. Unlock quest completion was not confirmed")
            return notAcquired()
        end
    end

    if bot.travel("callofkathool") == false then
        print("Kathool Adept: could not join callofkathool")
        return notAcquired()
    end
    if not runLockedQuest(10920, {
        { run = function() return equipRole("Solo Class") end },
        { map = "callofkathool", monster = "Mad Morsel",
            item = "Kathool's Morsel Consumed", qty = 1 },
    }, { choice = CLASS_ITEM }) then
        return notAcquired()
    end
    local spent = 0
    while not bot.inventory.owns(CLASS_ITEM) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS_ITEM) then
        print("Kathool Adept: The Kathool Adept reward was not received. Check the quest and inventory space")
        return notAcquired()
    end
    print("Kathool Adept: acquired")
    return true
end

if IS_MAIN then
    M.main()
end

return M
