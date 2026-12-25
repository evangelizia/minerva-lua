-- darkon.lua: shared helpers for the Darkon material farms
-- (bots/farm/materials/*), ported from Darkon/CoreDarkon.cs.
-- Functions answer true, or false and why.
--
--   local Darkon = require("lib.darkon")
--   Darkon.farmReceipt(qty)       -- quest 7324, default 222
--   Darkon.teeth(qty)             -- quest 7780, default 300
--   Darkon.lasGratitude(qty)      -- quest 8001, default 300
--   Darkon.astravianMedal(qty)    -- quest 8257, default 300
--   Darkon.aMelody(qty)           -- quest 8396, default 300
--   Darkon.banditsCorrespondence(qty) -- quest 8531, default 3000
--   Darkon.sukisPrestige(qty)     -- quest 8602, default 300
--   Darkon.ancientRemnant(qty)    -- quest 8641, default 300
--   Darkon.wheelOfFortune(flowerQty, scaleQty) -- quest 8688, 1000/1000
--   Darkon.unfinishedMusicalScore(qty)         -- theworld drop, 300
--   Darkon.farmDubloon(qty)                    -- quest 9394, default 222
--
-- Every material quest is repeatable and shares its chain
-- value with the chapter-final quest before it, so the loops
-- accept it directly (the slot reads complete from the story
-- run) and turn it in once per round of hunts, the way Skua's
-- registered-quest loops do. The story prerequisite each farm
-- names in CoreDarkon runs first; the Elegy chapters skip
-- their own completed quests. Skua's EquipClass(Farm/Solo)
-- swaps, GearStore and AttackWithoutTarget flags are not
-- ported: fights use the equipped class, so bring a
-- solo-capable class for the boss hunts (La, The Sun,
-- Regulus/Titania/Aurola, Empress' Finger, Ancient Mecha).
-- Not ported: the Second/Third errands (7325/7326; FarmReceipt
-- is the First Errand only, as the Arcana merge uses it) and
-- the max-all wrapper.

local Shared = require("lib.shared")

local M = {}

local Eridani = require("bots.story.elegy-of-madness.02-eridani")
local Astravia = require("bots.story.elegy-of-madness.03-astravia")
local AstraviaCastle = require("bots.story.elegy-of-madness.04-astravia-castle")
local AstraviaJudgement = require("bots.story.elegy-of-madness.05-astravia-judgement")
local EridaniPast = require("bots.story.elegy-of-madness.06-eridani-past")
local ElegyOfMadness = require("bots.story.elegy-of-madness.00-elegy-of-madness")
local FirstObservatory = require("bots.story.elegy-of-madness.08-first-observatory")
local GenesisGarden = require("bots.story.elegy-of-madness.09-genesis-garden")
local TheWorld = require("bots.story.elegy-of-madness.10-the-world")

local function have(item, qty)
    return bot.inventory.count(item) >= qty
end

local function allHave(items)
    for _, need in ipairs(items) do
        if not have(need.item, need.qty) then return false end
    end
    return true
end

local function huntMapId(map, mapId, item, qty, quest)
    local arrived = bot.travel(map)
    if arrived == false then return false, "could not join " .. tostring(map) end
    local cell
    for id, row in pairs(engine.placements()) do
        if tonumber(id) == mapId then
            cell = row.cell
            break
        end
    end
    if not cell then return false, "no placement for monster " .. mapId end
    return Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false, quest = quest })
end

-- Runs one repeatable material quest until every output item
-- reaches its quantity: accept, hunt the turn-in needs, turn
-- in, repeat. spec: label, quest, items = {{item, qty}...},
-- map (default map for needs without one), needs, story,
-- choice, beforeLoop.
function M.farmQuest(spec)
    for _, need in ipairs(spec.items) do
        Shared.withdrawBank(need.item)
    end
    if allHave(spec.items) then return true end
    if spec.story then spec.story() end
    if spec.beforeLoop then
        local ok, err = spec.beforeLoop()
        if not ok then return false, err end
    end
    for _, need in ipairs(spec.items) do
        bot.drop.add(need.item)
    end
    -- Only the outputs this farm asked for gate the turn-in: quest
    -- 8688 always grants a Jus Divinum Scale alongside the flower,
    -- and a scale that cannot land (a full bag keeps the new stack
    -- out) must not abort a flower-only farm after a good turn-in.
    local rewardNames = {}
    for _, need in ipairs(spec.items) do
        if (need.qty or 0) > 0 then
            rewardNames[#rewardNames + 1] = need.item
        end
    end
    print("Darkon: farming " .. spec.items[1].item .. " x" .. spec.items[1].qty
        .. " (quest " .. spec.quest .. ")")
    while not allHave(spec.items) do
        local q, acceptErr = Shared.acceptQuest(spec.quest)
        if not q then
            return false, "quest " .. spec.quest .. " did not accept: "
                .. tostring(acceptErr)
        end
        for _, need in ipairs(spec.needs) do
            local ok, err
            if need.mapId then
                ok, err = huntMapId(need.map or spec.map, need.mapId,
                    need.item, need.qty or 1, q)
            else
                ok, err = Shared.huntItem(need.map or spec.map, need,
                    { timeout = false, quest = q })
            end
            if not ok then
                return false, "quest " .. spec.quest .. " hunt "
                    .. tostring(need.item) .. " failed: " .. tostring(err)
            end
        end
        if q.isReady() then
            local turned, turnErr = Shared.turnIn(q, {
                register_rewards = true, choice = spec.choice,
                only_reward_names = rewardNames })
            if not turned then
                return false, "quest " .. spec.quest .. " turn-in failed: "
                    .. tostring(turnErr)
            end
            q.waitChain()
        elseif q.status() == "completed" then
            -- The server completed the quest on the last pickup.
        else
            return false, "quest " .. spec.quest .. " not ready after hunts: "
                .. tostring(q.turnInProblem())
        end
        bot.wait(250)
    end
    return true
end

local function farm(label, quest, item, qty, spec)
    spec.label = label
    spec.quest = quest
    spec.items = { { item = item, qty = qty } }
    return M.farmQuest(spec)
end

function M.farmReceipt(qty)
    -- Skua presells held bananas (item 52924) before the loop:
    -- a full banana stack can break the errand turn-in.
    -- The receipt is an always-given reward (no choice to pick);
    -- passing it as an explicit choice fails the turn-in.
    local ok, err = farm("Darkon's Receipt", 7324, "Darkon's Receipt", qty or 222, {
        map = "arcangrove",
        beforeLoop = function()
            if bot.inventory.count(52924) > 0 then
                print("Darkon: preselling held bananas before the First Errand")
                bot.inventory.sell(52924, bot.inventory.count(52924))
            end
            return true
        end,
        needs = {
            { cell = "LeftBack", pad = "Left", item = "Banana", qty = 22 },
        },
    })
    if not ok then return false, err end
    return true
end

function M.teeth(qty)
    return farm("Teeth", 7780, "Teeth", qty or 300, {
        map = "eridani",
        story = function() Eridani.main() end,
        needs = {
            { monster = "Wolf-Like Creature", item = "Tooth", qty = 28 },
            { cell = "r4", pad = "Left", monster = "Creature 15",
              item = "Wisdom Tooth", qty = 4 },
        },
    })
end

function M.lasGratitude(qty)
    return farm("La's Gratitude", 8001, "La's Gratitude", qty or 300, {
        map = "astravia",
        story = function() Astravia.main() end,
        needs = {
            { monster = "Creature 27", item = "Broken Dog Tag", qty = 20 },
            { monster = "Creature 27", item = "Intact Dog Tag", qty = 5 },
        },
    })
end

function M.astravianMedal(qty)
    return farm("Astravian Medal", 8257, "Astravian Medal", qty or 300, {
        map = "astraviacastle",
        story = function() AstraviaCastle.main() end,
        needs = {
            { monster = "Creature 27", item = "Defaced Portrait", qty = 10 },
            { monster = "Creature 20", item = "Smashed Sculpture", qty = 4 },
            { monster = "The Sun", item = "Burned Banana", qty = 1 },
        },
    })
end

function M.aMelody(qty)
    return farm("A Melody", 8396, "A Melody", qty or 300, {
        map = "astraviajudge",
        story = function() AstraviaJudgement.main() end,
        needs = {
            { cell = "r3", pad = "Left", item = "Brass", qty = 10 },
            { cell = "r2", pad = "Left", item = "Sinew", qty = 10 },
            { monster = "La", item = "Knight's Favor", qty = 1 },
        },
    })
end

function M.banditsCorrespondence(qty)
    return farm("Bandit's Correspondence", 8531, "Bandit's Correspondence",
        qty or 3000, {
        map = "eridanipast",
        story = function() EridaniPast.main() end,
        needs = {
            { cell = "r3", pad = "Left", monster = "Dog",
              item = "Dogs Confiscated", qty = 12 },
            { cell = "r9", pad = "Left", monster = "Bandit",
              item = "Bandit Contraband", qty = 12 },
            { mapId = 19, item = "Seraphic Sparred", qty = 1 },
        },
    })
end

function M.sukisPrestige(qty)
    return farm("Suki's Prestige", 8602, "Suki's Prestige", qty or 300, {
        map = "astraviapast",
        story = function() ElegyOfMadness.main() end,
        needs = {
            { monster = "Regulus", item = "Regulus' Rematch Won", qty = 1 },
            { monster = "Titania", item = "Titania's Rematch Won", qty = 1 },
            { monster = "Aurola", item = "Aurola's Rematch Won", qty = 1 },
            { monster = "Astravian Soldier", item = "Soldiers Trained", qty = 8 },
        },
    })
end

function M.ancientRemnant(qty)
    return farm("Ancient Remnant", 8641, "Ancient Remnant", qty or 300, {
        map = "firstobservatory",
        story = function() FirstObservatory.main() end,
        needs = {
            { cell = "r7", pad = "Left", monster = "Ancient Creature",
              item = "Creature Samples", qty = 6 },
            { cell = "r6", pad = "Left", monster = "Ancient Turret",
              item = "Turret Pieces", qty = 12 },
            { monster = "Empress’ Finger", item = "Alprecha Observed", qty = 1 },
        },
    })
end

-- Quest 8688 rewards both Mourning Flower and Jus Divinum
-- Scale per turn-in. Either quantity may be 0 (the Arcana
-- merge farms flowers only) to skip that output.
function M.wheelOfFortune(flowerQty, scaleQty)
    flowerQty = flowerQty or 1000
    scaleQty = scaleQty or 1000
    local items = { { item = "Mourning Flower", qty = flowerQty } }
    if scaleQty > 0 then
        items[#items + 1] = { item = "Jus Divinum Scale", qty = scaleQty }
    end
    return M.farmQuest({
        label = "Mourning Flower",
        quest = 8688,
        items = items,
        map = "genesisgarden",
        story = function() GenesisGarden.main() end,
        needs = {
            { monster = "Long-eared Beast", item = "Beast Subject", qty = 7 },
            { monster = "Undead Humanoid", item = "Humanoid Subject", qty = 7 },
            { monster = "Ancient Mecha", item = "Replacement Parts", qty = 7 },
        },
    })
end

function M.unfinishedMusicalScore(qty)
    qty = qty or 300
    local item = "Unfinished Musical Score"
    Shared.withdrawBank(item)
    if have(item, qty) then return true end
    TheWorld.main()
    local chained, chainErr = Shared.updateChain(8733)
    if not chained then return false, chainErr end
    bot.drop.add(item)
    print("Darkon: farming " .. item .. " x" .. qty .. " off Encore Darkon")
    return Shared.huntMonster("theworld", "Encore Darkon", item, qty,
        { timeout = false })
end

function M.farmDubloon(qty)
    return farm("Bounty Hunter Dubloon", 9394, "Bounty Hunter Dubloon",
        qty or 222, {
        map = "dreadspace",
        needs = {
            { mapId = 48, item = "Trobble Captured", qty = 1 },
        },
    })
end

return M
