--- name: Dage Challenge Story
--- keywords: story, dage challenge, ultra dage, underworld, legion, training with dage, darkness for darkness's sake, power of the undead legion, fotia, isle of fotia

-- Dage Challenge Story, ported from
-- Story/Legion/DageChallengeStory.cs in refs/skua-scripts:
-- quests 8544-8546 (chain slot 449, values 1-3). Completing
-- Power of the Undead Legion opens Ultra Dage on the Isle of
-- Fotia. Items and quantities come from the quest definitions.
-- No class swaps, matching the other ports: fights use the
-- equipped class, so bring a solo-capable one for Dage the
-- Evil himself.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local SoulForgeHammer = require("bots.items.soulforge-hammer")
local HeadOfLegionBeast = require("bots.items.boosted.head-of-the-legion-beast")

local LABEL = "DageChallenge"
local OBSIDIAN_ROCK = "Obsidian Rock"
local MINING_QUEST = 2742

local function ensureBagItem(item, qty)
    if bot.inventory.count(item) >= qty then return true end
    Shared.ensureBag(item, qty)
    return bot.inventory.count(item) >= qty
end

-- Obsidian Rocks off the mining quest's monsters, Skua's
-- CoreLegion.ObsidianRock(10): members mine Fire Imps in
-- hydra, non-members Firestorm Hatchlings in firestorm behind
-- an UpdateQuest(1542) fake. The mining quest is accepted for
-- the drops and never turned in.
local function ensureObsidianRocks(qty)
    if ensureBagItem(OBSIDIAN_ROCK, qty) then return true end
    local ok, err = SoulForgeHammer.getSoulForgeHammer()
    if not ok then return false, err end
    if not engine.player.upgraded then
        Shared.updateChain(1542)
    end
    local q, acceptErr = Shared.acceptQuest(MINING_QUEST)
    if not q then
        return false, "quest " .. MINING_QUEST .. " did not accept: "
            .. tostring(acceptErr)
    end
    bot.drop.add(OBSIDIAN_ROCK)
    if engine.player.upgraded then
        ok, err = Shared.huntInCell("hydra", "Rune2", "Right", "Fire Imp",
            OBSIDIAN_ROCK, qty, { timeout = false, quest = q })
    else
        ok, err = Shared.huntInCell("firestorm", "r8", "Left",
            "Firestorm Hatchling", OBSIDIAN_ROCK, qty,
            { timeout = false, quest = q })
    end
    if not ok then
        return false, "Obsidian Rock hunt failed: " .. tostring(err)
    end
    return ensureBagItem(OBSIDIAN_ROCK, qty)
end

local function ensureSoulsOfHeresy(qty)
    local ok, err = HeadOfLegionBeast.soulsHeresy(qty)
    if not ok then return false, err end
    Shared.ensureBag("Souls of Heresy", qty)
    if bot.inventory.count("Souls of Heresy") < qty then
        return false, "Souls of Heresy not in the bag after the hunt"
    end
    return true
end

local QUESTS = {
    { id = 8544, reward = "Underworld Laurel", steps = {
        { map = "dage", monster = "Dage the Evil",
            item = "Dage Dueled", qty = 1 },
    } },
    { id = 8545, reward = "Underworld Medal", steps = {
        { run = function() Shared.ensureBag("Dage's Favor", 200) return true end },
        { map = "underworld", monster = "Dark Makai",
            item = "Dage's Favor", qty = 200 },
        { run = function() return ensureObsidianRocks(10) end },
        { run = function() return ensureSoulsOfHeresy(30) end },
    } },
    { id = 8546, reward = "Underworld Accolade", steps = {
        { map = "legionarena", monster = "Legion Fiend Rider",
            item = "Fiend Rider's Approval", qty = 1 },
        { map = "frozenlair", monster = "Lich Lord",
            item = "Lich Lord's Approval", qty = 1 },
        { map = "dagefortress", monster = "Grrrberus",
            item = "Grrrberus's Grr Grrr", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(8546)) then
        print(LABEL .. ": already complete (Ultra Dage access unlocked)")
        return true
    end
    bot.drop.add({
        "Underworld Medal", "Underworld Laurel", "Underworld Accolade",
        "Dage's Favor", OBSIDIAN_ROCK, "Souls of Heresy",
    })
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps)
        if not ok then
            print(LABEL .. ": " .. tostring(err))
            print(LABEL .. ": not complete")
            return false
        end
        if entry.reward
            and not Shared.waitFor(entry.reward, 1, { timeout = 5000 }) then
            print(LABEL .. ": " .. entry.reward
                .. " did not arrive after quest " .. entry.id)
            print(LABEL .. ": not complete")
            return false
        end
        print(LABEL .. ": quest " .. entry.id .. " complete")
    end
    print(LABEL .. ": complete (Ultra Dage access unlocked)")
    return true
end

M.dageChallenge = M.main

if IS_MAIN then
    M.main()
end

return M
