--- name: Awe Gears
--- keywords: awe gears, gear of awe, armor of awe, helm of awe, cape of awe, awe, relic, shard, fragment, museum
--- select[Item]: All, Armor of Awe, Helm of Awe, Cape of Awe

-- Awe Gears, a port of Good/GearOfAwe/GearofAllwe.cs without the
-- Blade: Armor of Awe (ArmorOfAwe.cs), Helm of Awe (HelmOfAwe.cs)
-- and Cape of Awe (CapeOfAwe.cs), each farmed through
-- CoreAwe.GetAweRelic. The Item selector picks one piece or All
-- (armor, then helm, then cape, the GearofAllwe order minus its
-- Blade of Awe step; the blade keeps its own
-- bots/items/boosted/blade-of-awe.lua). The ascended set is
-- bots/items/boosted/awe-ascension.lua.
--
-- Each relic turns shards into fragments through one of the three
-- quest variants per piece (base quest ids 4160 Pauldron, 4163
-- Breastplate, 4166 Vambrace, 4169 Gauntlet, 4172 Greaves, 4175
-- Helm, 4178 Cape): Guardian (base+1, level 35 and Blade of Awe
-- rep rank 5, Guardian Awe Pass from the tower), member Legendary
-- (base, level 55 and rep rank 10, Legendary Awe Pass from the
-- museum) or non-member (base+2, level 55 and rep rank 10, Armor
-- of Awe Pass). The relic is then bought from the Awe shop
-- (museum 1129), and the passes are banked after each finished
-- piece, as Skua does. Members farm the Pauldron the ArmorOfAwe.cs
-- way instead: Armor of Awe Pass, quest 4162 registered, Pauldron
-- Fragments hunted straight off Ultra Akriloth.
-- The Cape and Helm relics hunt behind DoomVault doors, so the
-- Cape runs the DoomVault story through the Binky door (quest
-- 2954) and settles r5, and the Helm runs the DoomVault B story
-- first, instead of pinning those cells sight unseen.
--
-- Guardian detection is the host client's intAQ flag where the
-- client runs, with the Guardian Patent as the headless fallback;
-- an account that reads as neither takes the member/non-member
-- path, which also works for guardians, just at the longer gates.
-- Fights use the equipped class, so bring a solo-capable one for
-- the ultras (Ultra Akriloth, Carnax, Ultra Blood Titan, ULTRA
-- Alteon, the Mutated Void Dragon and Undead Raxgore).

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local BoARep = require("bots.rep.blade-of-awe")
local Leveling = require("bots.farm.leveling")
local DoomVault = require("bots.story.doomvault.doomvault")
local DoomVaultB = require("bots.story.doomvault.doomvaultb")

local AWE_SHOP = 1129
local AWE_MAP = "museum"
local PASS_SHOP = 1130
local GUARDIAN_PASS_SHOP = 53
local GUARDIAN_PASS_MAP = "tower"

local PASSES = { "Legendary Awe Pass", "Guardian Awe Pass",
    "Armor of Awe Pass" }

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function bankPasses()
    for _, pass in ipairs(PASSES) do
        if bot.inventory.count(pass) > 0 then
            bot.inventory.bankDeposit(pass)
        end
    end
end

local guardianFlag
local function isGuardian()
    if guardianFlag ~= nil then return guardianFlag end
    guardianFlag = false
    if bot.isHost() then
        local called, value = pcall(engine.call, "get",
            "world.myAvatar.objData.intAQ")
        if called and (tonumber(value) or 0) > 0 then
            guardianFlag = true
            return guardianFlag
        end
    end
    if bot.inventory.owns("Guardian Patent") then
        guardianFlag = true
    end
    return guardianFlag
end

local boAUnlocked = false
local function repAndLevel(rank, level)
    if not boAUnlocked then
        BoARep.unlock()
        boAUnlocked = true
    end
    if not BoARep.main(rank) then
        return false, "Blade of Awe reputation did not reach rank "
            .. rank
    end
    if not Leveling.farm(level) then
        return false, "level did not reach " .. level
    end
    return true
end

local function ensurePass(shopId, map, passName)
    if Shared.ensureBag(passName, 1) then return true end
    print("Awe Gears: buying " .. passName .. " from shop " .. shopId)
    return Shared.buyAndWait(shopId, map, passName, 1)
end

local function buyAweItem(itemName)
    local bought, err = Shared.buyAndWait(AWE_SHOP, AWE_MAP, itemName, 1)
    if not bought then return false, err end
    print("Awe Gears: bought " .. itemName)
    return true
end

-- One relic, the CoreAwe.GetAweRelic way. spec: piece (Breastplate),
-- quest (the base Legendary id), fragments and shards per fragment,
-- map, monster, and the doomvault cells (cell, pad) where Skua pins
-- the fight instead of hunting the room.
function M.getAweRelic(spec)
    local relicName = spec.piece .. " Relic"
    local fragmentName = spec.piece .. " Fragment"
    local shardName = spec.piece .. " Shard"
    if bot.inventory.owns(relicName) then
        print("Awe Gears: " .. relicName .. " already owned")
        return true
    end

    local questId, passShop, passMap, passName, rank, level
    if isGuardian() then
        questId = spec.quest + 1
        passShop, passMap, passName = GUARDIAN_PASS_SHOP,
            GUARDIAN_PASS_MAP, "Guardian Awe Pass"
        rank, level = 5, 35
    elseif engine.player.upgraded then
        questId = spec.quest
        passShop, passMap, passName = PASS_SHOP, AWE_MAP,
            "Legendary Awe Pass"
        rank, level = 10, 55
    else
        questId = spec.quest + 2
        passShop, passMap, passName = PASS_SHOP, AWE_MAP,
            "Armor of Awe Pass"
        rank, level = 10, 55
    end

    local ok, err = repAndLevel(rank, level)
    if not ok then return false, err end
    ok, err = ensurePass(passShop, passMap, passName)
    if not ok then
        return false, err or ("could not get " .. passName)
    end

    bot.drop.add(shardName)
    bot.drop.add(fragmentName)
    print("Awe Gears: " .. relicName .. " via quest " .. questId
        .. " (" .. shardName .. " x" .. spec.shards .. " a turn-in, "
        .. spec.fragments .. " to go)")

    local farmed, farmErr = Shared.cycleQuest(questId, fragmentName,
        spec.fragments, nil, function()
            local q = bot.quest(questId)
            if spec.cell then
                return Shared.huntInCell(spec.map, spec.cell,
                    spec.pad or "Left", spec.monster, shardName,
                    spec.shards, { timeout = false, quest = q })
            end
            return Shared.huntMonster(spec.map, spec.monster,
                shardName, spec.shards,
                { timeout = false, quest = q })
        end)
    if not farmed then return false, farmErr end

    return buyAweItem(relicName)
end

local function relicStep(spec)
    return function() return M.getAweRelic(spec) end
end

-- The member Pauldron shortcut from ArmorOfAwe.cs; every other
-- account takes the generic relic path. Exported for Vainglory,
-- which needs the Pauldron Relic the same way.
function M.getPauldronRelic()
    if bot.inventory.owns("Pauldron Relic") then
        print("Awe Gears: Pauldron Relic already owned")
        return true
    end
    if isGuardian() or not engine.player.upgraded then
        return M.getAweRelic({ piece = "Pauldron", quest = 4160,
            fragments = 15, shards = 15, map = "gravestrike",
            monster = "Ultra Akriloth" })
    end

    local ok, err = repAndLevel(10, 55)
    if not ok then return false, err end
    ok, err = ensurePass(PASS_SHOP, AWE_MAP, "Armor of Awe Pass")
    if not ok then
        return false, err or "could not get Armor of Awe Pass"
    end

    bot.drop.add("Pauldron Fragment")
    local q, acceptErr = Shared.acceptQuest(4162)
    if not q then
        return false, "quest 4162 did not accept: "
            .. tostring(acceptErr)
    end
    print("Awe Gears: Pauldron Relic via quest 4162 (Pauldron "
        .. "Fragment x15 off Ultra Akriloth)")
    Shared.ensureBag("Pauldron Fragment", 15)
    local hunted, huntErr = Shared.huntMonster("gravestrike",
        "Ultra Akriloth", "Pauldron Fragment", 15,
        { timeout = false, quest = q })
    if not hunted then return false, huntErr end
    return buyAweItem("Pauldron Relic")
end

function M.getArmor()
    if bot.inventory.owns("Armor of Awe") then
        print("Awe Gears: Armor of Awe already owned")
        return true
    end
    local steps = {
        { "Pauldron Relic", M.getPauldronRelic },
        { "Breastplate Relic", relicStep({ piece = "Breastplate",
            quest = 4163, fragments = 10, shards = 10,
            map = "aqlesson", monster = "Carnax" }) },
        { "Vambrace Relic", relicStep({ piece = "Vambrace",
            quest = 4166, fragments = 15, shards = 15,
            map = "bloodtitan", monster = "Ultra Blood Titan" }) },
        { "Gauntlet Relic", relicStep({ piece = "Gauntlet",
            quest = 4169, fragments = 25, shards = 5,
            map = "alteonbattle", monster = "ULTRA Alteon" }) },
        { "Greaves Relic", relicStep({ piece = "Greaves",
            quest = 4172, fragments = 10, shards = 15,
            map = "bosschallenge", monster = "Mutated Void Dragon" }) },
    }
    for _, step in ipairs(steps) do
        print("Awe Gears: " .. step[1])
        local ok, err = step[2]()
        if not ok then return false, err end
    end
    local bought, buyErr = buyAweItem("Armor of Awe")
    if not bought then return false, buyErr end
    bankPasses()
    print("Awe Gears: Armor of Awe acquired")
    return true
end

function M.getHelm()
    if bot.inventory.owns("Helm of Awe") then
        print("Awe Gears: Helm of Awe already owned")
        return true
    end
    local called, done = pcall(DoomVaultB.main)
    if not called then
        return false, "DoomVault B story failed: " .. tostring(done)
    end
    if not done then
        return false, "DoomVault B story did not complete"
    end
    local ok, err = M.getAweRelic({ piece = "Helm", quest = 4175,
        fragments = 10, shards = 5, map = "doomvaultb", cell = "r26",
        pad = "Left", monster = "Undead Raxgore" })
    if not ok then return false, err end
    local bought, buyErr = buyAweItem("Helm of Awe")
    if not bought then return false, buyErr end
    bankPasses()
    print("Awe Gears: Helm of Awe acquired")
    return true
end

function M.getCape()
    if bot.inventory.owns("Cape of Awe") then
        print("Awe Gears: Cape of Awe already owned")
        return true
    end
    if not DoomVault.binkyDoor() then
        return false, "DoomVault Binky door did not open (quest 2954)"
    end
    local entered, enterErr = DoomVault.enterCell("r5")
    if not entered then
        return false, "could not reach doomvault r5: " .. tostring(enterErr)
    end
    bot.combat.rules("Binky", "rules.binky")
    local ok, err = M.getAweRelic({ piece = "Cape", quest = 4178,
        fragments = 1, shards = 1, map = "doomvault", cell = "r5",
        pad = "Left", monster = "Binky" })
    if not ok then return false, err end
    local bought, buyErr = buyAweItem("Cape of Awe")
    if not bought then return false, buyErr end
    bankPasses()
    print("Awe Gears: Cape of Awe acquired")
    return true
end

local PIECES = {
    { name = "Armor of Awe", farm = M.getArmor },
    { name = "Helm of Awe", farm = M.getHelm },
    { name = "Cape of Awe", farm = M.getCape },
}

function M.main(itemName)
    local selected = itemName or input("Item", "All")
    if selected == "All" then
        for _, piece in ipairs(PIECES) do
            print("Awe Gears: " .. piece.name)
            local ok, err = piece.farm()
            if not ok then
                print("Awe Gears: " .. piece.name .. " failed: "
                    .. tostring(err))
                return false
            end
        end
        print("Awe Gears: all pieces acquired")
        return true
    end
    for _, piece in ipairs(PIECES) do
        if piece.name == selected then
            local ok, err = piece.farm()
            if not ok then
                print("Awe Gears: " .. piece.name .. " failed: "
                    .. tostring(err))
            end
            return ok
        end
    end
    print("Awe Gears: unknown Item selection " .. tostring(selected))
    return false
end

if IS_MAIN then
    M.main()
end

return M
