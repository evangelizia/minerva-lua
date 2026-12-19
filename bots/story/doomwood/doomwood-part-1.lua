--- name: Doomwood Part 1
--- keywords: doomwood part 1, doomwood, doomwood forest, chopping maul, necrotower, necro u, temple of the light, temple, mad scientist lab, story

-- Doomwood Part 1, ported from CoreDoomwood's DoomwoodForest,
-- ChoppingMaul, NecroTower, NecroU, TempleOfTheLight and
-- MadScientistsLab sections, in that order. Item quantities come
-- from the quest definitions (the Temple levels ask for more
-- than Skua's hunt counts in places). Skua's EquipClass swaps
-- are not ported, as in the other saga ports: fights use the
-- equipped class. Quest 1090 hunts one placement by MonMapID and
-- 1170 is a plain boss kill (its quest asks for nothing), the
-- way Skua drives them.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function huntMapIdStep(map, mapId, item)
    return { run = function()
        bot.travel(map)
        local cell
        for id, row in pairs(engine.placements()) do
            if tonumber(id) == mapId then
                cell = row.cell
                break
            end
        end
        if not cell then
            return false, "no placement for monster " .. mapId
        end
        return Shared.huntInCell(map, cell, "Left", mapId, item, 1,
            { timeout = false })
    end }
end

local function killBossStep(map, monster)
    return { run = function()
        if not bot.travel(map) then
            return false, "could not join " .. map
        end
        bot.checkpoint()
        local result = bot.kill(monster, { timeout = 120000 })
        bot.checkpoint(nil)
        if result ~= "killed" then
            return false, monster .. " fight ended: " .. tostring(result)
        end
        return true
    end }
end

local function buyScrollOfCurePetrification()
    local item = "Scroll of Cure Petrification"
    Shared.withdrawBank(item)
    if bot.inventory.count(item) + bot.inventory.count(item, "house") >= 1 then
        return true
    end
    local called, bought, err = pcall(function()
        return bot.shop(287, "temple"):buy(item, 1)
    end)
    if not called then
        return false, item .. ": shop 287 failed: " .. tostring(bought)
    end
    if not bought then
        return false, item .. ": " .. tostring(err)
    end
    if not Shared.waitFor(item, 1, { timeout = 5000 }) then
        return false, item .. " did not arrive after buying it"
    end
    return true
end

local QUESTS = {
    -- Doomwood Forest
    { id = 1080, steps = {} },
    { id = 1064, steps = {
        { map = "doomwood", monster = "Doomwood Ectomancer",
          item = "Ball of Ectoplasm", qty = 3 },
        { map = "doomwood", monster = "Doomwood Bonemuncher",
          item = "Bonespike Collar", qty = 4 },
        { map = "doomwood", cell = "r8", pad = "Right",
          monster = "Doomwood Soldier", item = "Distal Fingerbone", qty = 4 },
    } },
    { id = 1065, steps = {
        { map = "doomwood", collect = {
            { send = 423, item = "Warrior Rescued", qty = 5 },
        } },
    } },
    { id = 1066, steps = {
        { map = "doomwood", cell = "r6", pad = "Right",
          item = "Warrior Reinforced", qty = 1 },
    } },
    { id = 1067, steps = {
        { map = "doomwood", collect = {
            { send = 422, item = "Path Cleared", qty = 1 },
        } },
    } },
    { id = 1068, steps = {
        { map = "doomwood", monster = "Undead Paladin",
          item = "Journal Entry", qty = 1 },
    } },
    { id = 1069, steps = {
        { map = "doomwood", monster = "Doomwood Bonemuncher",
          item = "Muncher Mandibles", qty = 3 },
        { map = "doomwood", monster = "Doomwood Bonemuncher",
          item = "Stained Skulls", qty = 3 },
        { map = "doomwood", monster = "Doomwood Ectomancer",
          item = "Ecto-Coated Cloth Scraps", qty = 3 },
        { map = "doomwood", monster = "Doomwood Soldier",
          item = "Fractured Tibia", qty = 3 },
    } },
    { id = 1070, steps = {
        { map = "doomundead", collect = {
            { send = 427, item = "Reached Keep", qty = 1 },
        } },
        { map = "doomundead", cell = "r3", pad = "Right",
          item = "Light Knight Lifeforce", qty = 5 },
    } },
    { id = 1089, steps = {} },
    -- Chopping Maul
    { id = 1081, steps = {
        { map = "maul", collect = {
            { send = 435, item = "Hideout Unhidden", qty = 1 },
        } },
    } },
    { id = 1082, steps = {
        { map = "maul", collect = {
            { send = 434, item = "Stinky Candle Placed", qty = 13 },
        } },
    } },
    { id = 1083, steps = {
        { map = "maul", monster = "Personal Chopper",
          item = "Chopper Quarantined", qty = 2 },
        { map = "maul", monster = "Slimeskull",
          item = "Slimeskull Quarantined", qty = 6 },
    } },
    { id = 1084, steps = {
        { map = "maul", cell = "r2", pad = "Left",
          item = "Body Part Donation", qty = 10 },
        { map = "maul", collect = {
            { send = 436, item = "Piles o' Parts", qty = 2 },
        } },
    } },
    { id = 1085, steps = {
        { map = "maul", monster = "Creature Creation",
          item = "Creature Uncreated", qty = 1 },
    } },
    -- Necro Tower
    { id = 1087, steps = {
        { map = "necrotower", cell = "r2", pad = "Left",
          monster = "Doomwood Treeant", item = "Pain-per", qty = 5 },
        { map = "necrotower", cell = "r2", pad = "Left",
          monster = "Slimeskull", item = "Toxic Goo", qty = 5 },
    } },
    { id = 1088, steps = {
        { map = "doomwood", monster = "Doomwood Soldier",
          item = "Tombstone-Tuff (tm) Case", qty = 1 },
        { map = "doomwood", monster = "Doomwood Soldier",
          item = "Nekron CruelPix Camera", qty = 1 },
    } },
    { id = 1090, steps = {
        huntMapIdStep("necrotower", 4, "Seal Components"),
    } },
    { id = 1091, steps = {
        { map = "necrotower", collect = {
            { send = 438, item = "Books Read", qty = 1 },
        } },
    } },
    { id = 1092, steps = {} },
    { id = 1093, steps = {} },
    { id = 1094, steps = {} },
    { id = 1095, steps = {} },
    { id = 1096, steps = {} },
    { id = 1097, steps = {} },
    { id = 1098, steps = {} },
    { id = 1099, steps = {} },
    { id = 1100, steps = {} },
    { id = 1101, steps = {} },
    -- Necro U
    { id = 1112, steps = {
        { map = "necrou", monster = "Ghoul", item = "Ghoul Silenced", qty = 10 },
    } },
    { id = 1113, steps = {
        { map = "necrou", collect = {
            { send = 450, item = "Ghoulstone Placed", qty = 5 },
        } },
    } },
    { id = 1114, steps = {
        { map = "necrou", monster = "Ghoul", item = "Undead Wishes", qty = 1 },
        { map = "necrou", monster = "Doomwood Soldier",
          item = "Undead Dreams", qty = 1 },
        { map = "necrou", monster = "Doomwood Soldier",
          item = "Undead Ambitions", qty = 1 },
    } },
    { id = 1115, steps = {
        { map = "necrou", collect = {
            { send = 449, item = "Boneset Bloom", qty = 6 },
        } },
    } },
    { id = 1116, steps = {
        { map = "necrou", monster = "Doomwood Soldier",
          item = "Back Bone", qty = 3 },
        { map = "necrou", monster = "Doomwood Soldier",
          item = "Hip Bone", qty = 3 },
    } },
    { id = 1117, steps = {
        { map = "necrou", collect = {
            { send = 451, item = "Bonemuncher Collar", qty = 3 },
        } },
        { map = "necrou", monster = "Doomwood Treeant",
          item = "Splint-wood", qty = 7 },
    } },
    { id = 1118, steps = {
        { map = "necrou", collect = {
            { send = 452, item = "Slime-bubble", qty = 5 },
        } },
        { map = "necrou", monster = "Slimeskull",
          item = "Sheet of Slime", qty = 5 },
    } },
    { id = 1119, steps = {
        { map = "necrou", collect = {
            { send = 453, item = "Smooshed-Slime Eyes", qty = 5 },
        } },
    } },
    { id = 1120, steps = {
        { map = "necrou", monster = "Doomwood Soldier",
          item = "Empty Skull", qty = 6 },
    } },
    { id = 1121, steps = {
        { map = "necrou", collect = {
            { send = 454, item = "Skull", qty = 3 },
        } },
        { map = "necrou", collect = {
            { send = 455, item = "Shelleton Shell", qty = 3 },
        } },
        { map = "necrou", monster = "Shelleton",
          item = "Shelleton Bale Culled", qty = 3 },
    } },
    { id = 1154, steps = {} },
    { id = 1170, steps = {
        killBossStep("vordredboss", "Ultra Vordred"),
    } },
    -- Temple of the Light
    { id = 1123, steps = {
        { map = "temple", cell = "r2", pad = "Up", monster = "Slimeskull",
          item = "Slimeskull Trophy", qty = 5 },
        { map = "temple", cell = "r2", pad = "Up",
          monster = "Doomwood Bonemuncher", item = "Munched Boneshard", qty = 5 },
        { map = "temple", cell = "r2", pad = "Up", monster = "Shelleton",
          item = "Shelleton Shrapnel", qty = 5 },
    } },
    { id = 1124, steps = {
        { map = "temple", collect = {
            { send = 456, item = "Corrupted Rune", qty = 6 },
        } },
        { map = "temple", cell = "r3", pad = "Up", monster = "Undead Mage",
          item = "Necrotic Rune", qty = 10 },
        { map = "temple", cell = "r3", pad = "Up",
          monster = "Doomwood Ectomancer", item = "Ecto-Covered Rune", qty = 3 },
    } },
    { id = 1125, steps = {
        { map = "temple", cell = "r4", pad = "Up", monster = "Ghoul",
          item = "Ghoulish Gear", qty = 1 },
        { map = "temple", cell = "r4", pad = "Up", monster = "Lich",
          item = "Haunted Habiliment", qty = 1 },
    } },
    { id = 1126, steps = {
        { map = "temple", collect = {
            { send = 457, item = "Aether Torch", qty = 8 },
        } },
        { map = "temple", cell = "r5", pad = "Up",
          monster = "Skeletal Fire Mage", item = "Flame Extinguished", qty = 10 },
    } },
    { id = 1127, steps = {
        { map = "temple", monster = "Doomwood Ectomancer",
          item = "Auroral Key", qty = 1 },
    } },
    { id = 1128, steps = {
        { map = "temple", cell = "r2", pad = "Up",
          monster = "Doomwood Bonemuncher", item = "Masticated Mandible", qty = 5 },
        { map = "temple", cell = "r7", pad = "Up",
          monster = "Sanguine Souleater", item = "Freed Soul", qty = 5 },
    } },
    { id = 1129, steps = {
        { map = "temple", collect = {
            { send = 458, item = "Cast-Off Armor", qty = 12 },
        } },
    } },
    { id = 1130, steps = {
        { map = "temple", monster = "Doomwood Ectomancer",
          item = "Ectoplasmic Orb", qty = 1 },
        { map = "temple", monster = "Skeletal Fire Mage",
          item = "Conflagration Orb", qty = 1 },
    } },
    { id = 1131, steps = {
        { map = "temple", collect = {
            { send = 459, item = "Anti-Ghoulstone", qty = 8 },
        } },
        { map = "temple", monster = "Ghoul", item = "Ghouls Gone", qty = 10 },
    } },
    { id = 1132, steps = {
        { map = "temple", monster = "Doomwood Ectomancer",
          item = "Luminous Key", qty = 1 },
    } },
    { id = 1133, steps = {
        { map = "temple", collect = {
            { send = 460, item = "Benevolence Beacon", qty = 10 },
        } },
        { map = "temple", monster = "Sanguine Souleater",
          item = "Souls Soothed", qty = 10 },
    } },
    { id = 1134, steps = {
        { map = "temple", monster = "Slimeskull",
          item = "Slime-Soaked Skull", qty = 1 },
        { map = "temple", monster = "Doomwood Ectomancer",
          item = "Ecto-Covered Core", qty = 1 },
    } },
    { id = 1135, steps = {
        { map = "temple", collect = {
            { send = 461, item = "Aether Orb", qty = 12 },
        } },
    } },
    { id = 1137, steps = {
        { map = "temple", monster = "Doomwood Soldier",
          item = "Skull", qty = 15 },
    } },
    { id = 1138, steps = {
        { map = "temple", monster = "Ghoul", item = "Incandescent Key", qty = 1 },
    } },
    { id = 1139, steps = {
        { map = "temple", collect = {
            { send = 462, item = "Warning Skull", qty = 10 },
        } },
    } },
    { id = 1140, steps = {
        { map = "temple", monster = "Doomwood Bonemuncher",
          item = "Spiky Collar", qty = 1 },
        { map = "temple", monster = "Skeleton",
          item = "Vertebrae Trophy", qty = 1 },
    } },
    { id = 1141, steps = {
        { map = "temple", monster = "Undead Mage",
          item = "Tattered Necronomicon", qty = 5 },
        { map = "temple", monster = "Skeletal Fire Mage",
          item = "Scorched Necronomicon", qty = 5 },
    } },
    { id = 1142, steps = {
        { map = "temple", collect = {
            { send = 463, item = "Bonemuncher Bones", qty = 6 },
        } },
        { map = "temple", monster = "Shelleton",
          item = "Screaming Shell-skull", qty = 10 },
        { map = "temple", monster = "Skeleton",
          item = "Grinning Jawbone", qty = 3 },
    } },
    { id = 1143, steps = {
        { map = "temple", monster = "Lich", item = "Radiant Key", qty = 1 },
    } },
    { id = 1144, steps = {
        { map = "temple", monster = "Dracolich", item = "Temple Key", qty = 1 },
    } },
    { id = 1145, steps = {
        { map = "temple", collect = {
            { send = 464, item = "Untorn Tome Page", qty = 10 },
        } },
    } },
    { id = 1146, steps = {
        { map = "temple", monster = "Doomwood Bonemuncher",
          item = "Restored Tome Page", qty = 10 },
    } },
    { id = 1147, steps = {
        { map = "temple", monster = "Cryptkeeper Lich",
          item = "Final Tome Page", qty = 1 },
    } },
    { id = 1148, steps = {
        { map = "temple", cell = "r2", pad = "Up", monster = "Shelleton",
          item = "Basilisk's Scale", qty = 1 },
        { map = "temple", cell = "r2", pad = "Up", monster = "Shelleton",
          item = "Scroll of Magic Inversion", qty = 1 },
        { run = buyScrollOfCurePetrification },
    } },
    -- Mad Scientist Lab
    { id = 1155, steps = {
        { map = "lab", collect = {
            { send = 488, item = "Busted Guitar Found", qty = 1 },
        } },
    } },
    { id = 1156, steps = {
        { map = "lab", monster = "Ant Giant", item = "Guitar String", qty = 15 },
    } },
    { id = 1157, steps = {
        { map = "lab", collect = {
            { send = 489, item = "Box of Tuning Knobs", qty = 3 },
        } },
        { map = "lab", monster = "Ant Giant", item = "Tuning Knob", qty = 3 },
    } },
    { id = 1158, steps = {
        { map = "lab", monster = "Ant Giant",
          item = "Miniature Lightning Rod", qty = 17 },
    } },
    { id = 1159, steps = {
        { map = "lab", monster = "Ant Giant",
          item = "Transmitter Component", qty = 20 },
    } },
    { id = 1160, steps = {
        { map = "lab", collect = {
            { send = 490, item = "Equipment Charged", qty = 6 },
        } },
    } },
    { id = 1161, steps = {
        { map = "lab", collect = {
            { send = 491, item = "Spool of Red Wire", qty = 7 },
        } },
        { map = "lab", monster = "Giant Scorpion",
          item = "Spool of Blue Wire", qty = 10 },
    } },
    { id = 1162, steps = {
        { map = "lab", monster = "Ant Giant", item = "Missing Dial", qty = 15 },
    } },
    { id = 1163, steps = {
        { map = "lab", collect = {
            { send = 492, item = "Amp Placed", qty = 10 },
        } },
    } },
    { id = 1164, steps = {
        { map = "mountain", collect = {
            { send = 493, item = "Mountaintop Reached", qty = 1 },
        } },
    } },
    { id = 1169, steps = {
        { map = "mountain", collect = {
            { send = 494, item = "Atmosphere Charged", qty = 1 },
        } },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(1169)) then
        print("DoomwoodPart1: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("DoomwoodPart1: " .. tostring(err))
            print("DoomwoodPart1: not complete")
            return false
        end
    end
    print("DoomwoodPart1: complete")
    return true
end

M.doomwoodPart1 = M.main

if IS_MAIN then
    M.main()
end

return M
