--- name: Doomwood Part 3
--- keywords: doomwood part 3, doomwood, thorngarde, stonewood, techdungeon, stonewooddeep, techfortress, story, blinding light of destiny

-- Doomwood Part 3, ported from CoreDoomwood's Thornsgarde, Stonewood,
-- TechDungeon, StonewoodForest and TechFortress sections: quests
-- 7589-7653, ending at The Final Form. Completing The Thing (7646)
-- opens Forging a Friendship (7650, the Pink Blade of Destruction).
-- Find my Stuff (7595) and Save my Friends (7596) click whole node
-- lists, so they use Shared.collectSends; the Stonewood Forest
-- cutscene quests wait for the Cut2 cell after turn-in, the way Skua
-- waits there. Skua's EquipClass(Solo/Farm) swaps are not ported, as
-- in the other saga ports: fights use the equipped class. Items,
-- quantities and map nodes come from the quest definitions and the
-- Skua sections (the wiki has no Thornsgarde page; its Tech Fortress
-- location page confirms that map and its monsters).

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function collectSendsStep(map, sends, items)
    return { run = function()
        return Shared.collectSends(map, sends, items, { timeout = 180000 })
    end }
end

local function afterCutscene()
    local spent = 0
    while spent < 15000 do
        if bot.cell() == "Cut2" then break end
        spent = spent + bot.wait(500)
    end
    bot.wait(2500)
    return true
end

local CUTSCENE = { afterTurnIn = afterCutscene }

local QUESTS = {
    -- Thornsgarde
    { id = 7589, steps = {
        { map = "thorngarde", monster = "CryptHacker",
            item = "CryptHacker Slain", qty = 4 },
        { map = "thorngarde", monster = "NecroDrone",
            item = "NecroDrone Slain", qty = 1 },
        { map = "thorngarde", monster = "NecroMech",
            item = "NecroMech Slain", qty = 1 },
    } },
    { id = 7590, steps = {
        { map = "thorngarde", collect = {
            { send = 7485, item = "Villager Released", qty = 5 },
        } },
        { map = "thorngarde", monster = "NecroMech",
            item = "Deadtech Key", qty = 5 },
    } },
    { id = 7591, steps = {
        { map = "thorngarde", monster = "NecroMech",
            item = "Deadtech Sample", qty = 10 },
    } },
    { id = 7592, steps = {
        { map = "thorngarde", monster = "CryptHacker",
            item = "CryptHacker Dismantled", qty = 8 },
    } },
    { id = 7593, steps = {
        { map = "thorngarde", monster = "CryptHacker",
            item = "Cured Meat", qty = 3 },
        { map = "thorngarde", monster = "NecroMech",
            item = "Bag of Grain", qty = 3 },
        { map = "thorngarde", monster = "NecroDrone",
            item = "Jug of Water", qty = 5 },
    } },
    { id = 7594, steps = {
        { map = "thorngarde", collect = {
            { send = 7486, item = "Talk to Kyger", qty = 1 },
        } },
    } },
    { id = 7595, steps = {
        collectSendsStep("thorngarde", { 7487, 7488 }, {
            { item = "Kyger's Journal", qty = 1 },
            { item = "Dad's Medallion", qty = 1 },
        }),
        { map = "thorngarde", monster = "NecroDrone",
            item = "Kyger's Bunny", qty = 1 },
    } },
    { id = 7596, steps = {
        collectSendsStep("thorngarde", { 7489, 7490, 7491 }, {
            { item = "Yuto Rescued", qty = 1 },
            { item = "Zorn Rescued", qty = 1 },
            { item = "Hakka Rescued", qty = 1 },
        }),
        { map = "thorngarde", monster = "NecroMech",
            item = "NecroMech Slain", qty = 3 },
    } },
    { id = 7597, steps = {
        { map = "thorngarde", monster = "CryptHacker",
            item = "Deadtech Wiring", qty = 10 },
    } },
    { id = 7598, steps = {
        { map = "thorngarde", monster = "CryptHacker",
            item = "CryptHacker Headgear", qty = 1 },
        { map = "thorngarde", monster = "NecroDrone",
            item = "Deadtech Pieces", qty = 5 },
    } },
    { id = 7599, steps = {
        { map = "thorngarde", monster = "NecroMech",
            item = "NecroMech Slain", qty = 5 },
        { map = "thorngarde", monster = "CryptHacker",
            item = "CryptHacker Slain", qty = 5 },
        { map = "thorngarde", monster = "NecroDrone",
            item = "NecroDrone Slain", qty = 5 },
    } },
    { id = 7600, steps = {
        { map = "thorngarde", monster = "Zyrus the BioKnight",
            item = "Zyrus Slain", qty = 1 },
    } },
    { id = 7601, steps = {
        { map = "thorngarde", monster = "NecroDrone",
            item = "Deadtech Power Core", qty = 7 },
        { map = "thorngarde", monster = "NecroMech",
            item = "NecroMech Targeting Systems", qty = 5 },
        { map = "thorngarde", monster = "CryptHacker",
            item = "CryptHacker Circuitry", qty = 15 },
        { map = "thorngarde", monster = "Zyrus the BioKnight",
            item = "BioKnight Engine", qty = 3 },
    } },
    -- Stonewood
    { id = 7603, steps = {
        { map = "stonewood", monster = "NecroDrone",
            item = "Deadtech Slain", qty = 10 },
    } },
    { id = 7604, steps = {
        { map = "stonewood", collect = {
            { send = 7510, item = "Doomwood Acorn", qty = 6 },
        } },
        { map = "stonewood", monster = "Doomwood Treeant",
            item = "Treeant Pollen", qty = 8 },
    } },
    { id = 7605, steps = {
        { map = "stonewood", monster = "NecroDrone",
            item = "Fresh Marrow", qty = 8 },
        { map = "stonewood", monster = "NecroMech",
            item = "Pristine Wishbone", qty = 1 },
    } },
    { id = 7606, steps = {
        { map = "stonewood", collect = {
            { send = 7511, item = "Follow the Trail", qty = 4 },
        } },
        { map = "stonewood", collect = {
            { send = 7512, item = "Find the Axe", qty = 1 },
        } },
    } },
    { id = 7607, steps = {
        { map = "stonewood", monster = "BioKnight",
            item = "BioKnight Defeated", qty = 1 },
    } },
    { id = 7608, steps = {
        { map = "stonewood", collect = {
            { send = 7513, item = "Pull the Axe", qty = 1 },
        } },
    } },
    -- TechDungeon
    { id = 7609, steps = {
        { map = "techdungeon", monster = "NecroMech",
            item = "Dungeon Keycard", qty = 6 },
    } },
    { id = 7610, steps = {
        { map = "techdungeon", collect = {
            { send = 7515, item = "Prisoner Freed", qty = 6 },
        } },
        { map = "techdungeon", monster = "Rotting Rat",
            item = "Rat Slain", qty = 10 },
    } },
    { id = 7611, steps = {
        { map = "techdungeon", cell = "r4", pad = "Left",
            monster = "DoomBorg Guard", item = "Guard Armor Piece", qty = 5 },
        { map = "techdungeon", cell = "r4", pad = "Left",
            monster = "DoomBorg Guard", item = "Guard Helm", qty = 1 },
        { map = "techdungeon", cell = "r4", pad = "Left",
            monster = "DoomBorg Guard", item = "Deadtech Polearm", qty = 1 },
    } },
    { id = 7612, steps = {
        { map = "techdungeon", collect = {
            { send = 7514, item = "Passage Granted", qty = 1 },
        } },
    } },
    { id = 7613, steps = {
        { map = "techdungeon", collect = {
            { send = 7516, item = "Liberate the Prisoners", qty = 1 },
        } },
    } },
    { id = 7614, steps = {
        { map = "techdungeon", collect = {
            { send = 7517, item = "Exit Reached!", qty = 1 },
        } },
        { map = "techdungeon", monster = "DoomBorg Guard",
            item = "Deadtech Guard Slain", qty = 12 },
    } },
    { id = 7615, steps = {
        { map = "techdungeon", monster = "Kalron the Cryptborg",
            item = "Kalron Slain", qty = 1 },
    } },
    -- Stonewood Forest
    { id = 7623, steps = {
        { map = "stonewooddeep", collect = {
            { send = 7528, item = "Find Stellaria", qty = 1 },
        } },
    }, opts = CUTSCENE },
    { id = 7624, steps = {
        { map = "stonewooddeep", cell = "r2", pad = "Right",
            monster = "Asherion", item = "Defeat Asherion", qty = 1 },
    } },
    { id = 7625, steps = {
        { map = "stonewooddeep", collect = {
            { send = 7529, item = "Meet Kyger at the Axe", qty = 1 },
        } },
    }, opts = CUTSCENE },
    { id = 7626, steps = {
        { map = "stonewooddeep", cell = "r2", pad = "Right",
            monster = "Doomwood Treeant", item = "Sturdy Wood", qty = 8 },
        { map = "stonewooddeep", collect = {
            { send = 7530, item = "Dry Grass", qty = 8 },
        } },
    } },
    { id = 7627, steps = {
        { map = "stonewooddeep", cell = "r3", pad = "Right",
            monster = "Doomwood Treeant", item = "Area Cleared", qty = 10 },
        { map = "stonewooddeep", collect = {
            { send = 7531, item = "Target Dummy Built", qty = 6 },
        } },
    } },
    { id = 7628, steps = {
        { map = "stonewooddeep", cell = "r3", pad = "Left",
            monster = "Target Dummy", item = "Target Dummy Slain", qty = 6 },
    } },
    { id = 7629, steps = {
        { map = "stonewooddeep", cell = "r3", pad = "Right",
            monster = "Doomwood Slime", item = "Slime Slain", qty = 10 },
    } },
    { id = 7630, steps = {
        { map = "stonewooddeep", cell = "r3", pad = "Right",
            monster = "Doomwood Slime", item = "Stolen Armor", qty = 7 },
    } },
    { id = 7631, steps = {
        { map = "stonewooddeep", cell = "r7", pad = "Left",
            monster = "CryptHacker", item = "Crypthacker Slain", qty = 10 },
        { map = "stonewooddeep", cell = "r7", pad = "Left",
            monster = "CryptHacker", item = "Unidentified Clue", qty = 1 },
    } },
    { id = 7632, steps = {
        { map = "stonewooddeep", monster = "CryptHacker",
            item = "A Clue!", qty = 6 },
    } },
    { id = 7633, steps = {
        { map = "stonewooddeep", cell = "r3", pad = "Right",
            monster = "Doomwood Slime", item = "Acid Ooze", qty = 6 },
        { map = "stonewooddeep", cell = "r7", pad = "Right",
            monster = "NecroDrone", item = "Explosive Tech", qty = 6 },
    } },
    { id = 7634, steps = {
        { map = "stonewooddeep", collect = {
            { send = 7532, item = "Nest Located", qty = 1 },
        } },
    } },
    { id = 7635, steps = {
        { map = "stonewooddeep", collect = {
            { send = 7533, item = "Head Back to the Axe", qty = 1 },
        } },
    }, opts = CUTSCENE },
    { id = 7636, steps = {
        { map = "stonewooddeep", monster = "Sir Kut",
            item = "Sir Kut Defeated", qty = 1 },
    } },
    -- TechFortress
    { id = 7637, steps = {
        { map = "techfortress", monster = "CryptHacker",
            item = "Crypthacker CPU", qty = 5 },
    } },
    { id = 7638, steps = {
        { map = "techfortress", monster = "NecroDrone",
            item = "NecroDrone Slain", qty = 5 },
    } },
    { id = 7639, steps = {
        { map = "techfortress", monster = "CryptHacker",
            item = "Crypthacker Data", qty = 3 },
    } },
    { id = 7640, steps = {
        { map = "techfortress", collect = {
            { send = 7561, item = "Signal Asherion", qty = 1 },
        } },
        { map = "techfortress", monster = "NecroDrone",
            item = "Flare", qty = 1 },
    } },
    { id = 7641, steps = {
        { map = "techfortress", monster = "NecroDrone",
            item = "NecroMedals", qty = 5 },
    } },
    { id = 7642, steps = {
        { map = "techfortress", monster = "NecroMech",
            item = "NecroMech Data", qty = 3 },
    } },
    { id = 7643, steps = {
        { map = "techfortress", monster = "CPU", item = "CPU Slain", qty = 1 },
    } },
    { id = 7644, steps = {
        { map = "techfortress", monster = "DoomBorg Guard",
            item = "DoomBorg Guard Slain", qty = 5 },
    } },
    { id = 7645, steps = {
        { map = "techfortress", monster = "DoomBorg Guard",
            item = "DoomBorg Circuitry", qty = 3 },
    } },
    { id = 7646, steps = {
        { map = "techfortress", monster = "Vortrix",
            item = "Vortrix Slain", qty = 1 },
    } },
    { id = 7653, steps = {
        { map = "techfortress", monster = "MechaVortrix",
            item = "MechaVortrix Slain", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(7646))
        and Shared.chainCompleted(bot.quest(7653)) then
        print("DoomwoodPart3: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("DoomwoodPart3: " .. tostring(err))
            print("DoomwoodPart3: not complete")
            return false
        end
    end
    print("DoomwoodPart3: complete")
    return true
end

M.doomwoodPart3 = M.main

if IS_MAIN then
    M.main()
end

return M
