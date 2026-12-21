--- name: Void Lodestone
--- keywords: void lodestone, lodestone, arcane lodestone, mercury elixir, acheron, forge, doomwood
--- select[Stop at Arcane Lodestone]: No, Yes

-- Void Lodestone, extracted from the Acheron step of
-- bots/enhancement/00-unlock-forge-enchantment so the item can
-- be farmed on its own: the ??? item off repeated quest 5710
-- turn-ins (Dark Gem hunts in darkfortress, or ruins for
-- members), Arcane Lodestone from quest 5723 (Bronze Key off
-- Stray Mana and Silver Key off Living Brimstone in dreadfire,
-- Golden Key bought at house shop 336), Mercury Elixir from
-- quest 5757 (The Lost in battleunderb), then the merge buy at
-- shop 1381 in doomwood. Ported from the same Skua forge flow
-- the unlock script follows.
--
-- M.getVoidLodestone(opts) is exported for scripts that need
-- the item (the forge unlock still carries its own copy);
-- opts.stopAtArcane stops after the Arcane Lodestone instead
-- of buying the Void Lodestone.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")

local LABEL = "VoidLodestone"
local QUESTION_MARK_ID = 38565

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function darkGemMap()
    return engine.player.upgraded and "ruins" or "darkfortress"
end

local function turnDarkBoxQuest()
    local q, err = Shared.acceptQuest(5710)
    if not q then
        return false, "quest 5710 did not accept: " .. tostring(err)
    end
    local ok, huntErr = Shared.huntMonster(darkGemMap(), "Dark Elemental",
        "Dark Gem", 1, { timeout = false, quest = q })
    if not ok then return false, huntErr end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = false })
    if not turned then
        return false, "quest 5710 turn-in failed: " .. tostring(turnErr)
    end
    return true
end

local function ensureQuestionMark()
    if bot.inventory.owns(QUESTION_MARK_ID) then return true end
    -- 5710's turn-in rechecks its Dark Box + Dark Key accept
    -- requirements server-side (member monthly chest items
    -- from quest 1238): without both, every turn-in refuses
    -- with "Missing Required Item" even holding the Dark Gem.
    local hasBox = bot.inventory.owns(38566)
    local hasKey = bot.inventory.owns(38567)
    if not hasBox or not hasKey then
        print(LABEL .. ": Required items (Dark Box, Dark Key)"
            .. " are missing from inventory.")
        print(LABEL .. ": Dark Key: " .. (hasKey and "✔️" or "❌"))
        print(LABEL .. ": Dark Box: " .. (hasBox and "✔️" or "❌"))
        return false, "Dark Box and Dark Key are required to turn in"
            .. " quest 5710 (member monthly chest items from quest 1238)"
    end
    bot.drop.add(QUESTION_MARK_ID)
    bot.drop.add("Dark Potion")
    while not bot.inventory.owns(QUESTION_MARK_ID) do
        local ok, err = turnDarkBoxQuest()
        if not ok then return false, err end
        if not bot.inventory.owns(QUESTION_MARK_ID) then
            Shared.waitFor(QUESTION_MARK_ID, 1, { timeout = 5000 })
        end
    end
    return true
end

local function buyGoldenKey()
    if bot.inventory.count("Golden Key") >= 1 then return true end
    engine.send("house", 1, engine.player.name)
    bot.wait(5000)
    local called, bought, err = pcall(function()
        return bot.shop(336, bot.player.map):buy("Golden Key")
    end)
    if not called then
        return false, "Golden Key buy failed: " .. tostring(bought)
    end
    if not bought then
        return false, "Golden Key buy failed: " .. tostring(err)
    end
    local spent = 0
    while bot.inventory.count("Golden Key") < 1 and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    return bot.inventory.count("Golden Key") >= 1
end

local function ensureArcaneLodestone()
    if bot.inventory.owns("Arcane Lodestone") then
        return Shared.ensureBag("Arcane Lodestone", 1)
    end
    local ok, err = ensureQuestionMark()
    if not ok then return false, err end
    if not bot.inventory.owns(QUESTION_MARK_ID) then
        print(LABEL .. ": Cannot Accept Quest Without Item \"???\"")
        return false
    end
    ok, err = Class.runQuest(5723, {
        { map = "dreadfire", monster = "Stray Mana",
            item = "Bronze Key", qty = 1 },
        { map = "dreadfire", monster = "Living Brimstone",
            item = "Silver Key", qty = 1 },
        { run = buyGoldenKey },
    })
    if not ok then return false, err end
    if not Shared.ensureBag("Arcane Lodestone", 1) then
        return false, "Arcane Lodestone did not arrive after quest 5723"
    end
    return true
end

function M.getVoidLodestone(opts)
    opts = opts or {}
    if opts.stopAtArcane then
        local ok, err = ensureArcaneLodestone()
        if not ok then return false, err end
        print(LABEL .. ": acquired (Arcane Lodestone)")
        return true
    end
    if bot.inventory.owns("Void Lodestone") then
        if not Shared.ensureBag("Void Lodestone", 1) then
            return false, "Void Lodestone owned but could not be drawn to the bag"
        end
        print(LABEL .. ": already owned")
        return true
    end
    local ok, err = ensureArcaneLodestone()
    if not ok then return false, err end
    if not bot.inventory.owns("Mercury Elixir") then
        ok, err = Class.runQuest(5757, {
            { map = "battleunderb", monster = "The Lost",
                item = "Mercury Elixir", qty = 1 },
        })
        if not ok then return false, err end
        if not Shared.waitFor("Mercury Elixir", 1, { timeout = 10000 }) then
            return false, "Mercury Elixir did not arrive after quest 5757"
        end
    end
    local bought, buyErr = Shared.buyAndWait(1381, "doomwood", "Void Lodestone")
    if not bought then
        return false, "Void Lodestone buy failed: " .. tostring(buyErr)
    end
    if not Shared.ensureBag("Void Lodestone", 1) then
        return false, "Void Lodestone did not arrive in the bag after buying it"
    end
    print(LABEL .. ": acquired")
    return true
end

M.acquire = M.getVoidLodestone
M.ensureArcaneLodestone = ensureArcaneLodestone

function M.main()
    local ok, err = M.getVoidLodestone({
        stopAtArcane = input("Stop at Arcane Lodestone", "No") == "Yes",
    })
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
