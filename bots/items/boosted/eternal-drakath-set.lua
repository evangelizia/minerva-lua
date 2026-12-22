--- name: Eternal Drakath Set
--- keywords: eternal drakath set, drakath the eternal, eternalchaos, drakath armor, original drakath armor, dages scroll fragment, hero's valiance

-- Eternal Drakath Set, ported from Chaos/EternalDrakathSet.cs
-- (getSet) and Chaos/DrakathsArmor.cs: Drakath Armor first
-- (13 Lords of Chaos, then Build Drakath's Armor 3882 for the
-- shop token), Drakath's Sword off Champion of Chaos, then the
-- 8457 ingredients: Spirit Orb 2000, Crystallized Chaos 800,
-- Star Fragment 33, Death's Oversight 5 and Reality Shard 200.
-- One 8457 turn-in pays the whole set; Hero's Valiance needs
-- Drakath the Eternal from it.
--
-- Reused instead of reimplemented: the 13 Lords of Chaos saga,
-- Blinding Light of Destiny (Fewest Hours, bots/items/boosted/blinding-light-of-destiny),
-- Chaos rep (bots/rep/chaos, rank 10 for 3882), Blade of Awe
-- (bots/items/boosted/blade-of-awe, itself a 3882 turn-in), Unidentified 13
-- (bots/farm/nation/unidentified-13), the StarSinc story
-- (bots/story/starsinc) and the 4413/8456 cycles, Spirit Orbs
-- (lib.minecrafting's farmSpiritOrbs), and the 3596 daily for
-- Dage's Scroll Fragments (one per day: a shortfall reports
-- itself and reruns tomorrow resume from the bag and bank).
--
-- Not ported, matching the other ports: Skua's Solo/Farm class
-- swaps (fights use the equipped class, so bring a solo-capable
-- one for Champion of Chaos and Death). Skua's Reality Shard
-- loop targets 200 against its own 300 entry check; quantities
-- here come from the 8457 definition.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "EternalDrakath"

local Shared = require("lib.shared")
local Class = require("lib.class")
local MineCrafting = require("lib.minecrafting")
local ChaosRep = require("bots.rep.chaos")
local BladeOfAwe = require("bots.items.boosted.blade-of-awe")
local Uni13 = require("bots.farm.nation.unidentified-13")
local BlindingLight = require("bots.items.boosted.blinding-light-of-destiny")
local ChaosLords = require("bots.story.chaos-lords.00-chaos-lords")
local StarSinc = require("bots.story.starsinc")

local ARMOR_TOKEN = 60796
local SWORD_ID = 25286
local FRAGMENT = "Dage's Scroll Fragment"
local SHARD = "Reality Shard"

local function sagaMain(module, label)
    local called, result = pcall(function() return module.main() end)
    if not called then
        return false, label .. " failed: " .. tostring(result)
    end
    if result == false then
        return false, label .. " did not complete"
    end
    return true
end

-- Dage's Scroll Fragment pays one per day (quest 3596, six Chaos
-- Power Increased off anything in Mount Doomskull b1), so a
-- shortfall stops for the remaining days instead of spinning.
local function ensureFragments(quant)
    Shared.withdrawBank(FRAGMENT)
    local attempts = 0
    while bot.inventory.count(FRAGMENT) < quant and attempts < quant do
        attempts = attempts + 1
        local ok, err = Class.runQuest(3596, {
            { map = "mountdoomskull", cell = "b1", pad = "Left",
                item = "Chaos Power Increased", qty = 6 },
        })
        if not ok then
            return false, "Dage's Scroll Fragment daily did not complete ("
                .. bot.inventory.count(FRAGMENT) .. "/" .. quant
                .. "); rerun tomorrow: " .. tostring(err)
        end
    end
    if bot.inventory.count(FRAGMENT) < quant then
        return false, "Dage's Scroll Fragment daily did not complete ("
            .. bot.inventory.count(FRAGMENT) .. "/" .. quant
            .. "); rerun tomorrow"
    end
    return true
end

local function ensureFaceOfChaos()
    bot.drop.add(25322)
    local ok, err = Shared.huntMonster("ultradrakath", "Champion of Chaos",
        25322, 1, { timeout = false })
    if not ok then
        return false, "Face of Chaos hunt failed: " .. tostring(err)
    end
    return true
end

-- Build Drakath's Armor (3882) for the shop token, then buy
-- Drakath Armor at shop 994 in confrontation.
-- The token farm behind both confrontation buys: 13 Lords of
-- Chaos, then 3882 (Blinding Light of Destiny, Chaos rank 10,
-- Blade of Awe, Uni13 x3, Le Chocolat, 13 Dage's Scroll
-- Fragments, Treasure Chest x100, Face of Chaos). Exported for
-- Awescended, which buys Original Drakath Armor with the same
-- token.
local function ensureArmorToken()
    local ok, err = sagaMain(ChaosLords, "13 Lords of Chaos")
    if not ok then return false, err end
    Shared.withdrawBank(ARMOR_TOKEN)
    if not bot.inventory.owns(ARMOR_TOKEN) then
        local blodOk, blodErr = BlindingLight.getBLoD({ method = "Fewest Hours" })
        if not blodOk then
            return false, "Blinding Light of Destiny: " .. tostring(blodErr)
        end
        if not ChaosRep.main(10) or (bot.faction("Chaos").rank or 0) < 10 then
            return false, "Chaos reputation did not reach rank 10"
        end
        if not BladeOfAwe.main() then
            return false, "Blade of Awe did not arrive"
        end
        if not Shared.ensureBag(17585, 1) then
            return false, "Blade of Awe is not in the bag"
        end
        local uniOk, uniErr = Uni13.farmUni13(3)
        if not uniOk then
            return false, "Unidentified 13 farm failed: " .. tostring(uniErr)
        end
        if bot.inventory.count("Le Chocolat") < 1 then
            local bought, buyErr = Shared.buyAndWait(194, "hyperspace", "Le Chocolat")
            if not bought then
                return false, "Le Chocolat buy failed: " .. tostring(buyErr)
            end
        end
        ok, err = ensureFragments(13)
        if not ok then return false, err end
        bot.drop.add("Treasure Chest")
        ok, err = Class.runQuest(3882, {
            { map = "swordhavenundead", cell = "Left", pad = "Right",
                item = "Treasure Chest", qty = 100 },
            { run = ensureFaceOfChaos },
        })
        if not ok then
            return false, "Build Drakath's Armor failed: " .. tostring(err)
        end
        Shared.withdrawBank(ARMOR_TOKEN)
        if not bot.inventory.owns(ARMOR_TOKEN) then
            return false, "Build Drakath's Armor turn-in yielded no reward token"
        end
    end
    return true
end

local function ensureDrakathArmor()
    if bot.inventory.owns("Drakath Armor") then return true end
    local ok, err = ensureArmorToken()
    if not ok then return false, err end
    local bought, buyErr = Shared.buyAndWait(994, "confrontation", "Drakath Armor")
    if not bought then
        return false, "Drakath Armor buy failed: " .. tostring(buyErr)
    end
    if not bot.inventory.owns("Drakath Armor") then
        return false, "Drakath Armor did not arrive after buying it"
    end
    return true
end

local function ensureSword()
    if bot.inventory.owns(SWORD_ID) then return true end
    bot.drop.add(SWORD_ID)
    print(LABEL .. ": farming Drakath's Sword off Champion of Chaos")
    local ok, err = Shared.huntMonster("ultradrakath", "Champion of Chaos",
        SWORD_ID, 1, { timeout = false })
    if not ok then
        return false, "Drakath's Sword hunt failed: " .. tostring(err)
    end
    return true
end

local function ensureSpiritOrbs(quant)
    if bot.inventory.count("Spirit Orb") >= quant then return true end
    Shared.withdrawBank("Spirit Orb")
    local ok, err = MineCrafting.farmSpiritOrbs(quant)
    if not ok then
        return false, "Spirit Orb farm failed: " .. tostring(err)
    end
    return true
end

local function ensureCrystals()
    if bot.inventory.count("Crystallized Chaos") >= 800 then return true end
    bot.drop.add("Crystallized Chaos")
    print(LABEL .. ": farming 800 Crystallized Chaos in chaoslab")
    local ok, err = Shared.huntInCell("chaoslab", "r3", "Center",
        "Chaorrupted Moglin", "Crystallized Chaos", 800, { timeout = false })
    if not ok then
        return false, "Crystallized Chaos hunt failed: " .. tostring(err)
    end
    return true
end

local function ensureStarFragments()
    Shared.withdrawBank("Star Fragment")
    if bot.inventory.count("Star Fragment") >= 33 then return true end
    local ok, err = sagaMain(StarSinc, "StarSinc story")
    if not ok then return false, err end
    ok, err = Shared.cycleQuest(4413, "Star Fragment", 33, nil, function()
        return Shared.huntMonster("starsinc", "Living Star",
            "Living Star Defeated", 30, { timeout = false })
    end)
    if not ok then
        return false, "Star Fragment farm failed: " .. tostring(err)
    end
    return true
end

local function ensureDeathsOversight()
    if bot.inventory.count(61825) >= 5 then return true end
    Shared.withdrawBank(61825)
    Shared.updateChain(3799)
    bot.drop.add(61825)
    print(LABEL .. ": farming 5 Death's Oversight off Death")
    local ok, err = Shared.huntInCell("shadowattack", "Boss", "Left",
        "Death", 61825, 5, { timeout = false })
    if not ok then
        return false, "Death's Oversight hunt failed: " .. tostring(err)
    end
    return true
end

local function ensureRealityShards()
    Shared.withdrawBank(SHARD)
    if bot.inventory.count(SHARD) >= 200 then return true end
    local ok, err = Shared.cycleQuest(8456, SHARD, 200, nil, function()
        return Shared.huntMonster("eternalchaos", "Chaos Time Fairy",
            "Preserved Chaos Fairy Wing", 5, { timeout = false })
    end)
    if not ok then
        return false, "Reality Shard farm failed: " .. tostring(err)
    end
    return true
end

-- Farm the 8457 set; targetItem defaults to Drakath the Eternal,
-- the piece Hero's Valiance needs. One turn-in pays every piece.
function M.getSet(targetItem)
    local target = targetItem or "Drakath the Eternal"
    if bot.inventory.owns(target) then
        print(LABEL .. ": already owned")
        return true
    end
    bot.drop.add(target)
    bot.drop.add(SWORD_ID)

    local ok, err = ensureDrakathArmor()
    if not ok then return false, err end
    ok, err = ensureSword()
    if not ok then return false, err end

    local q, acceptErr = Shared.acceptQuest(8457, { skip_once = true })
    if not q then
        return false, "quest 8457 did not accept: " .. tostring(acceptErr)
    end

    ok, err = ensureSpiritOrbs(2000)
    if not ok then return false, err end
    ok, err = ensureCrystals()
    if not ok then return false, err end
    ok, err = ensureStarFragments()
    if not ok then return false, err end
    ok, err = ensureDeathsOversight()
    if not ok then return false, err end
    ok, err = ensureRealityShards()
    if not ok then return false, err end

    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest 8457 turn-in failed: " .. tostring(turnErr)
    end
    if not Shared.waitFor(target, 1, { timeout = 10000 }) then
        return false, tostring(target) .. " did not arrive after quest 8457"
    end
    print(LABEL .. ": acquired")
    return true
end

function M.getDrakathTheEternal()
    return M.getSet("Drakath the Eternal")
end

M.getDrakathArmor = ensureDrakathArmor

-- Original Drakath Armor shares the 3882 token and shop 994 with
-- Drakath Armor; Awescended turns this one in.
function M.getOriginalDrakathArmor()
    if bot.inventory.owns("Original Drakath Armor") then
        print(LABEL .. ": Original Drakath Armor already owned")
        return true
    end
    local ok, err = ensureArmorToken()
    if not ok then return false, err end
    local bought, buyErr = Shared.buyAndWait(994, "confrontation",
        "Original Drakath Armor")
    if not bought then
        return false, "Original Drakath Armor buy failed: " .. tostring(buyErr)
    end
    if not bot.inventory.owns("Original Drakath Armor") then
        return false, "Original Drakath Armor did not arrive after buying it"
    end
    print(LABEL .. ": Original Drakath Armor acquired")
    return true
end

M.acquire = M.getDrakathTheEternal

function M.main()
    local ok, err = M.getDrakathTheEternal()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
