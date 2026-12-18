--- name: Golden Blade of Fate
--- keywords: golden blade of fate, gbof, blade, weapon, item, mysterious stranger

-- Golden Blade of Fate, ported from Other/Weapons/GoldenBladeOfFate.cs:
-- the Mysterious Stranger's slot 230 chain (5669-5678), then The
-- Mysterious Reward (5679) in Yulgar's Inn pays the blade. Item and
-- quantity per step cross-checked against the wiki's Mysterious
-- Stranger's Quests page and the quest definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local BLADE = "Golden Blade of Fate"

local CHAIN = {
    { id = 5669, steps = {
        { map = "tutor", monster = "Horc Tutor Trainer",
            item = "Blade Fragments", qty = 6 },
    } },
    { id = 5670, steps = {
        { map = "prison", monster = "Piggy Drake",
            item = "Big Gold Coin", qty = 1 },
    } },
    { id = 5671, steps = {
        { map = "lavarun", monster = "Phedra", item = "A Feather", qty = 1 },
    } },
    { id = 5672, steps = {
        { map = "chaoscrypt", monster = "Chaorrupted Armor",
            item = "Armor Fragment", qty = 1 },
    } },
    { id = 5673, steps = {
        { map = "j6", monster = "Sketchy Frogzard",
            item = "White Scales", qty = 100 },
    } },
    { id = 5674, steps = {
        { map = "orcpath", collect = {
            { send = 5143, item = "Strong Scent", qty = 3 },
        } },
    } },
    { id = 5675, steps = {
        { map = "lair", monster = "Red Dragon",
            item = "Necrotic Shard", qty = 1 },
    } },
    { id = 5676, steps = {
        { map = "well", collect = {
            { send = 5144, item = "Ancient Skull", qty = 1 },
        } },
    } },
    { id = 5677, steps = {
        { map = "cellar", monster = "GreenRat",
            item = "Purification Dust", qty = 100 },
    } },
    { id = 5678, steps = {
        { map = "sepulchure", monster = "Dark Sepulchure",
            item = "Dark Spirit", qty = 1 },
    } },
}

local function runQuest(id, steps, opts)
    local ok, err = Class.runQuest(id, steps, opts)
    if not ok then
        print("GoldenBladeOfFate: " .. tostring(err))
    end
    return ok, err
end

function M.main()
    if bot.inventory.owns(BLADE) then
        print("GoldenBladeOfFate: already owned")
        return true
    end
    if not Shared.chainCompleted(bot.quest(5678)) then
        for _, entry in ipairs(CHAIN) do
            local ok, err = runQuest(entry.id, entry.steps)
            if not ok then
                print("GoldenBladeOfFate: not acquired")
                return false
            end
        end
    end
    local ok, err = runQuest(5679, {
        { map = "yulgar", collect = {
            { send = 5145, item = "Stranger Found", qty = 1 },
        } },
    }, { register_rewards = true })
    if not ok then
        print("GoldenBladeOfFate: not acquired")
        return false
    end
    if not bot.inventory.owns(BLADE) then
        if not Shared.waitFor(BLADE, 1, { timeout = 5000 }) then
            print("GoldenBladeOfFate: the blade did not arrive after the turn-in")
            return false
        end
    end
    print("GoldenBladeOfFate: acquired")
    return true
end

M.getGBoF = M.main

if IS_MAIN then
    M.main()
end

return M
