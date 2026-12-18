--- name: Celestial Arena
--- keywords: story, queen of monsters, celestial arena, extra, celestialarenab, celestialarenac, celestialarenad

-- Celestial Arena, ported from
-- QueenofMonsters/Extra/CelestialArena.cs. Quests 6013-6042
-- (chain slot 249) through celestialarenab, celestialarenac
-- and celestialarenad. Infernal Arena runs this first. Fights
-- with the equipped class; Skua's Solo class swaps and the
-- GearStore equipment save/restore around the run are not
-- ported, so bring a solo-capable class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("CelestialArena: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function run()
    if completedBefore(6042) then
        print("CelestialArena: already complete")
        return
    end

    killQuest(6013, "celestialarenab", {
        { monster = "Slork Construct", item = "Slork Construct Defeated", qty = 1 },
    })
    killQuest(6014, "celestialarenab", {
        { monster = "Azkorath Construct", item = "Azkorath Construct Defeated", qty = 1 },
    })
    killQuest(6015, "celestialarenab", {
        { monster = "Blessed Inquisitor", item = "Blessed Inquisitor Defeated", qty = 1 },
    })
    killQuest(6016, "celestialarenab", {
        { monster = "Lich Ravager Construct", item = "Lich Ravager Construct Defeated", qty = 1 },
    })
    killQuest(6017, "celestialarenab", {
        { monster = "Ring Guardian Construct", item = "Shurpu Construct Defeated", qty = 1 },
    })
    killQuest(6018, "celestialarenab", {
        { monster = "Serepthys Construct", item = "Serepthys Construct Defeated", qty = 1 },
    })
    killQuest(6019, "celestialarenab", {
        { monster = "Yaomo Construct", item = "Yaomo Construct Defeated", qty = 1 },
    })
    killQuest(6020, "celestialarenab", {
        { monster = "Cerberus Construct", item = "Cerberus Construct Defeated", qty = 1 },
    })
    killQuest(6021, "celestialarenab", {
        { monster = "Infernal Warrior Construct", item = "Infernal Warrior Construct Defeated", qty = 1 },
    })
    killQuest(6022, "celestialarenab", {
        { monster = "Infernal Warlord Construct", item = "Infernal Warlord Construct Defeated", qty = 1 },
    })

    killQuest(6023, "celestialarenac", {
        { monster = "Conquest Construct", item = "Conquest Construct Defeated", qty = 1 },
    })
    killQuest(6024, "celestialarenac", {
        { monster = "War Construct", item = "War Construct Defeated", qty = 1 },
    })
    killQuest(6025, "celestialarenac", {
        { monster = "Death Construct", item = "Death Construct Defeated", qty = 1 },
    })
    killQuest(6026, "celestialarenac", {
        { monster = "Famine Construct", item = "Famine Construct Defeated", qty = 1 },
    })
    killQuest(6027, "celestialarenac", {
        { monster = "Diabolical Warlord Construct", item = "Diabolical Warlord Construct Defeated", qty = 1 },
    })
    killQuest(6028, "celestialarenac", {
        { monster = "Undead Raxgore Construct", item = "Undead Raxgore Construct Defeated", qty = 1 },
    })
    killQuest(6029, "celestialarenac", {
        { monster = "Blessed Karok", item = "Blessed Karok Defeated", qty = 1 },
    })
    killQuest(6030, "celestialarenac", {
        { monster = "Kezeroth Construct", item = "Kezeroth Construct Defeated", qty = 1 },
    })
    killQuest(6031, "celestialarenac", {
        { monster = "Shadow Lord Construct", item = "Shadow Lord Construct Defeated", qty = 1 },
    })
    killQuest(6032, "celestialarenac", {
        { monster = "Desolich Construct", item = "Desolich Construct Defeated", qty = 1 },
    })

    -- Skua jumps r2-r10 before each of these; the jumps name each
    -- boss's cell, kept here as the hunt cell.
    killQuest(6033, "celestialarenad", {
        { monster = "Queen of Hope", item = "Queen of Hope Defeated", qty = 1 },
    })
    killQuest(6034, "celestialarenad", {
        { cell = "r2", pad = "Left", monster = "Malxas Construct", item = "Malxas Construct Defeated", qty = 1 },
    })
    killQuest(6035, "celestialarenad", {
        { cell = "r3", pad = "Left", monster = "Blessed Gladius", item = "Blessed Gladius Defeated", qty = 1 },
    })
    killQuest(6036, "celestialarenad", {
        { cell = "r4", pad = "Left", monster = "High Celestial Priest", item = "High Celestial Priest Defeated", qty = 1 },
    })
    killQuest(6037, "celestialarenad", {
        { cell = "r5", pad = "Left", monster = "Blessed Enfield", item = "Blessed Enfield Defeated", qty = 1 },
    })
    killQuest(6038, "celestialarenad", {
        { cell = "r6", pad = "Left", monster = "Avatar of Spirits", item = "Avatar of Spirits Defeated", qty = 1 },
    })
    killQuest(6039, "celestialarenad", {
        { cell = "r7", pad = "Left", monster = "Avatar of Time", item = "Avatar of Time Defeated", qty = 1 },
    })
    killQuest(6040, "celestialarenad", {
        { cell = "r8", pad = "Left", monster = "Avatar of Life", item = "Avatar of Life Defeated", qty = 1 },
    })
    killQuest(6041, "celestialarenad", {
        { cell = "r9", pad = "Left", monster = "Fallen Abezeth", item = "Fallen Abezeth Defeated", qty = 1 },
    })
    killQuest(6042, "celestialarenad", {
        { cell = "r10", pad = "Left", monster = "Aranx", item = "Final Challenger Defeated", qty = 1 },
    })
    print("CelestialArena: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
