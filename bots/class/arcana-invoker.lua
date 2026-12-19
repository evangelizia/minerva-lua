--- name: Arcana Invoker Class
--- keywords: arcana invoker, class, arcana, invoker, darkon, astravia, garden, elegy of madness

-- Arcana Invoker class unlock, ported from
-- Other/Classes/ArcanaInvoker[Non-Insignia].cs (GetAI).
-- Requires level 80 and the Elegy of Madness storyline
-- through The World. Quests 9693-9697 turn in the numbered
-- Arcana resources (0 is hunted in oaklore, 1-21 are bought
-- through the Arcana Invoker Resource Merge), then the
-- class is bought at shop 2436 in arcana and ranked up.
--
-- Reused instead of reimplemented: leveling
-- (bots/farm/leveling), Elegy of Madness
-- (bots/story/elegy-of-madness), the resource merge
-- (bots/farm/merges/arcana-invoker-resource) and the
-- rank-up farm (bots/farm/rank-up-class).
--
-- Not ported: the Badge (IODA) path — there is no web-badge
-- helper in Lua yet. Owning the class already short-circuits
-- to the rank-up below, as Skua's non-badge path does.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")
local Leveling = require("bots.farm.leveling")
local ElegyOfMadness = require("bots.story.elegy-of-madness.00-elegy-of-madness")
local ResourceMerge = require("bots.farm.merges.arcana-invoker-resource")
local RankUp = require("bots.farm.rank-up-class")

local CLASS_ITEM = "Arcana Invoker"
local LEVEL = 80

-- Item ids from quests 9693-9697. Ownership is checked by id as well as
-- name: a held copy whose bag row name does not match (or that sits in
-- the bank while it loads) must not read as missing.
local RESOURCES = {
    [0] = { id = 85450, name = "0 - The Fool's Humble Beginnings" },
    [1] = { id = 85452, name = "1 - The Magician's Desire" },
    [2] = { id = 85453, name = "2 - The High Priestess' Intuition" },
    [3] = { id = 85455, name = "3 - The Empress' Initiative" },
    [4] = { id = 85457, name = "4 - The Emperor's Authority" },
    [5] = { id = 85459, name = "5 - The Hierophant's Servitude" },
    [6] = { id = 85461, name = "6 - The Lovers' Embrace" },
    [7] = { id = 85463, name = "7 - The Chariot's Triumph" },
    [8] = { id = 85465, name = "8 - Justice's Righteousness" },
    [9] = { id = 85467, name = "9 - The Hermit's Solitude" },
    [10] = { id = 85469, name = "10 - Wheel of Fortune's Destiny" },
    [11] = { id = 85471, name = "11 - Strength's Fortitude" },
    [12] = { id = 85473, name = "12 - The Hanged Man's Discernment" },
    [13] = { id = 85475, name = "13 - Death's Mortality" },
    [14] = { id = 85477, name = "14 - Temperance's Frugality" },
    [15] = { id = 85479, name = "15 - Devilish Temptation" },
    [16] = { id = 85481, name = "16 - The Tower's Upheaval" },
    [17] = { id = 85483, name = "17 - The Star's Hope" },
    [18] = { id = 85485, name = "18 - The Moon's Illusion" },
    [19] = { id = 85487, name = "19 - The Sun's Optimism" },
    [20] = { id = 85489, name = "20 - Judgement's Absolution" },
    [21] = { id = 85491, name = "21 - The World's Voyage" },
}

local function farmResource(resource)
    return function()
        -- Turn-in spends from the bag, so a banked copy moves first.
        Shared.withdrawBank(resource.id)
        if bot.inventory.count(resource.id) >= 1 then return true end
        if bot.inventory.owns(resource.id)
            or bot.inventory.owns(resource.name) then
            Shared.ensureBag(resource.id, 1)
            if bot.inventory.count(resource.id) < 1
                and bot.inventory.count(resource.id, "house") > 0 then
                bot.inventory.bankDeposit(resource.id)
                Shared.withdrawBank(resource.id)
            end
            if bot.inventory.count(resource.id) >= 1 then return true end
            return false, resource.name
                .. " is owned but not in the bag"
                .. " (move it to your inventory)"
        end
        -- The resources are merge shop rows, not ingredients, so this is
        -- a buy (merge), not farmIngredient: that lookup only knows cost
        -- items and failed silently for every resource.
        print("ArcanaInvoker: " .. resource.name .. " not held"
            .. " (bag id=" .. bot.inventory.count(resource.id)
            .. " bank id=" .. bot.inventory.count(resource.id, "bank")
            .. " house id=" .. bot.inventory.count(resource.id, "house")
            .. " bag name=" .. bot.inventory.count(resource.name)
            .. "); merging it")
        local ok = ResourceMerge.buy(resource.name, 1)
        if not ok then
            return false, "could not farm " .. resource.name
                .. " (bag id=" .. bot.inventory.count(resource.id)
                .. " bank id=" .. bot.inventory.count(resource.id, "bank")
                .. " house id=" .. bot.inventory.count(resource.id, "house")
                .. " bag name=" .. bot.inventory.count(resource.name)
                .. "; see Arcana Invoker Resource Merge log)"
        end
        return true
    end
end

local function resourceSteps(first, last)
    local steps = {}
    for n = first, last do
        steps[#steps + 1] = { run = farmResource(RESOURCES[n]) }
    end
    return steps
end

local function runQuest(id, steps)
    local ok, err = Class.runQuest(id, steps, { register_rewards = true })
    if not ok then
        print("ArcanaInvoker: " .. tostring(err))
    end
    return ok
end

local function notAcquired()
    print("ArcanaInvoker: not acquired")
    return false
end

local function doStory()
    if bot.quest(9697).isCompleted() then return true end
    if not Leveling.main(LEVEL) then return false end

    local called, result = pcall(function()
        return ElegyOfMadness.main()
    end)
    if not called or result == false then
        print("ArcanaInvoker: Elegy of Madness did not complete: "
            .. tostring(result))
        return false
    end
    if not bot.quest(8733).isCompleted() then
        print("ArcanaInvoker: The World completion was not confirmed. "
            .. "Class quests will not start")
        return false
    end

    local foolSteps = {
        { map = "oaklore", cell = "r1", pad = "Spawn",
            monster = "Undead Infantry",
            item = RESOURCES[0].id, qty = 1 },
    }
    for _, step in ipairs(resourceSteps(1, 4)) do
        foolSteps[#foolSteps + 1] = step
    end
    if not runQuest(9693, foolSteps) then return false end
    if not runQuest(9694, resourceSteps(5, 9)) then return false end
    if not runQuest(9695, resourceSteps(10, 14)) then return false end
    if not runQuest(9696, resourceSteps(15, 20)) then return false end
    if not runQuest(9697, resourceSteps(21, 21)) then return false end
    return true
end

function M.main(opts)
    opts = opts or {}
    local rankUp = opts.rankUpClass ~= false

    if bot.inventory.owns(CLASS_ITEM) then
        print("ArcanaInvoker: already owned")
        if rankUp then
            RankUp.rankUpClass(CLASS_ITEM, { label = "ArcanaInvoker" })
        end
        return true
    end

    if not doStory() then return notAcquired() end

    if not bot.inventory.owns(CLASS_ITEM) then
        local bought, buyErr = bot.shop(2436, "arcana")
            :buy(CLASS_ITEM, 1)
        if not bought then
            print("ArcanaInvoker: could not buy " .. CLASS_ITEM .. ": "
                .. tostring(buyErr))
            return notAcquired()
        end
        local spent = 0
        while not bot.inventory.owns(CLASS_ITEM) and spent < 10000 do
            spent = spent + bot.wait(250)
        end
        if not bot.inventory.owns(CLASS_ITEM) then
            print("ArcanaInvoker: " .. CLASS_ITEM .. " did not arrive "
                .. "after buying")
            return notAcquired()
        end
    end

    print("ArcanaInvoker: acquired")
    if rankUp then
        RankUp.rankUpClass(CLASS_ITEM, { label = "ArcanaInvoker" })
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
