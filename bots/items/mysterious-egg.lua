--- name: Mysterious Egg
--- keywords: mysterious egg, egg, manticore cub, 7 deadly dragons, heptagonal chest, item

-- Mysterious Egg, ported from Other/MysteriousEgg.cs: hunt the seven
-- dragon keys for The Mysterious Chest (6171) and take the egg (42497)
-- as the turn-in reward. The Sloth key sits behind quarantine, so the
-- Hazmat Suit temp armor from Protective Gear Required (5944, Lim's
-- quest at the Sloth gate) is taken first when it is not already worn.
-- Key dropper and location per key cross-checked against the wiki's
-- Key of Sloth page (Phlegnn, Sloth) and the Mysterious Egg (Pet) page,
-- which lists the seven dragon maps.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local Envy = require("bots.story.seven-deadly-dragons.06-envy")

local EGG = "Mysterious Egg"
local SUIT_TEMP = "Hazmat Suit (Temp)"
local KEY_QUEST = 6171

local function suitHeld()
    return bot.inventory.count(SUIT_TEMP, { temp = true }) >= 1
        or bot.inventory.count(SUIT_TEMP, "equipped") >= 1
end

-- Exported for the Sloth chapter of Seven Deadly Dragons, which
-- needs the same suit for the quarantine gate.
function M.ensureHazmatSuit()
    if suitHeld() then
        return true
    end
    print("MysteriousEgg: taking the Hazmat Suit for Sloth")
    local ok, err = Class.runQuest(5944, {
        { run = function()
            return Shared.collectSends("sloth", { 5381, 5380 }, {
                { item = "Hazmat Suit", qty = 1 },
                { item = "Hazmat Helmet", qty = 1 },
            })
        end },
    }, { skipCompleted = false, register_rewards = true })
    -- The temp armor may land worn instead of in the bag, which the
    -- turn-in reward wait cannot see; holding it is what matters.
    if suitHeld() then return true end
    return ok, err
end

local function ensureSlothKey()
    if bot.inventory.count("Key of Sloth") >= 1 then return true end
    local ok, err = M.ensureHazmatSuit()
    if not ok then return false, err end
    return Shared.huntItem("sloth", {
        monster = "Phlegnn", item = "Key of Sloth", qty = 1,
    }, { timeout = false })
end

local STEPS = {
    { map = "pride", cell = "r13", pad = "Left", monster = "Valsarian",
        item = "Key of Pride", qty = 1 },
    { map = "gluttony", cell = "Enter2", pad = "Top",
        monster = "Deflated Glutus", item = "Key of Gluttony", qty = 1 },
    { map = "greed", cell = "r16", pad = "Left", monster = "Goregold",
        item = "Key of Greed", qty = 1 },
    { run = ensureSlothKey },
    { map = "lust", monster = "Lascivia", item = "Key of Lust", qty = 1 },
    -- Maloth does not spawn until the Envy chain (slot 246) opens
    -- maloth, and updateChain(6000) is refused by the server on
    -- accounts that have not played it (the slot never moves), so
    -- play the Envy chapter instead: its turn-ins advance the slot
    -- for real. pcall because chapters raise on failure.
    { run = function()
        local called, result = pcall(function() return Envy.main() end)
        if not called then
            return false, "Envy chapter: " .. tostring(result)
        end
        return result ~= false
    end },
    { map = "maloth", monster = "Maloth", item = "Key of Envy", qty = 1 },
    { map = "wrath", monster = "Gorgorath", item = "Key of Wrath", qty = 1 },
}

function M.main()
    if bot.inventory.owns(EGG) then
        print("MysteriousEgg: already owned")
        return true
    end
    bot.drop.add(EGG)
    local ok, err = Class.runQuest(KEY_QUEST, STEPS, {
        choice = EGG,
        register_rewards = true,
    })
    if not ok then
        print("MysteriousEgg: " .. tostring(err))
        print("MysteriousEgg: not acquired")
        return false
    end
    if not bot.inventory.owns(EGG) then
        if not Shared.waitFor(EGG, 1, { timeout = 5000 }) then
            print("MysteriousEgg: the egg did not arrive after the turn-in")
            return false
        end
    end
    print("MysteriousEgg: acquired")
    return true
end

M.getMysteriousEgg = M.main

if IS_MAIN then
    M.main()
end

return M
