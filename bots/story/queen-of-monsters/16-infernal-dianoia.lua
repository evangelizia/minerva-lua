--- name: Infernal Dianoia
--- keywords: story, queen of monsters, infernal dianoia, extra, infernaldianoia, azalith, aranx, 10085, 10094

-- Infernal Dianoia, ported from
-- QueenofMonsters/Extra/InfernalDianoia.cs: quests 10085-10094
-- in infernaldianoia. Infernal Paradise runs first, the way
-- Skua calls it. Hunt and collect amounts come from the quest
-- definitions at runtime; Skua's EquipClass swaps are not
-- ported, as in the other saga ports, so fights use the
-- equipped class (bring solo-capable classes for the bosses).

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "InfernalDianoia"

local Shared = require("lib.shared")
local Class = require("lib.class")
local InfernalParadise = require("bots.story.queen-of-monsters.15-infernal-paradise")

local function turninRows(id)
    local q = bot.quest(id)
    local known, err = q.ensureKnown()
    if not known then return nil, err end
    local data = q.data()
    local rows = {}
    for _, need in ipairs((data and data.turnin) or {}) do
        rows[#rows + 1] = {
            id = need.item,
            qty = need.qty or 1,
            name = engine.inventory.nameOf(need.item),
        }
    end
    return rows
end

local function runSteps(id, steps)
    local ok, err = Class.runQuest(id, steps)
    if not ok then return false, err end
    return true
end

-- Skua's HuntMonsterQuest: kill one monster for every turn-in row.
local function huntQuest(id, map, monster)
    local rows, err = turninRows(id)
    if not rows then return false, err end
    local steps = {}
    for _, row in ipairs(rows) do
        if not row.name then
            return false, "quest " .. id .. " turn-in item "
                .. tostring(row.id) .. " has no name"
        end
        steps[#steps + 1] = { map = map, monster = monster,
            item = row.name, qty = row.qty }
    end
    return runSteps(id, steps)
end

-- Skua's MapItemQuest: click one map node for every turn-in row.
local function collectQuest(id, map, sends)
    local rows, err = turninRows(id)
    if not rows then return false, err end
    local items = {}
    for _, row in ipairs(rows) do
        if not row.name then
            return false, "quest " .. id .. " turn-in item "
                .. tostring(row.id) .. " has no name"
        end
        items[#items + 1] = { item = row.name, qty = row.qty }
    end
    return runSteps(id, {
        { run = function()
            return Shared.collectSends(map, sends, items,
                { timeout = 180000 })
        end },
    })
end

function M.main()
    if bot.quest(10094).isCompleted() then
        print(LABEL .. ": already complete")
        return true
    end

    if not InfernalParadise.main() then
        print(LABEL .. ": Infernal Paradise did not complete")
        return false
    end

    local steps = {
        function() return huntQuest(10085, "infernaldianoia", "Infernal Pegasus") end,
        function() return huntQuest(10086, "infernaldianoia", "Bright Dominion") end,
        function() return collectQuest(10087, "infernaldianoia", { 14174 }) end,
        function()
            return runSteps(10088, {
                { map = "infernaldianoia", monster = "Infernal Pegasus",
                    item = "Infernal Flame", qty = 10 },
                { map = "infernaldianoia", monster = "Bright Dominion",
                    item = "Golden Horn", qty = 5 },
            })
        end,
        function() return huntQuest(10089, "infernaldianoia", "Fallen Arthelyn") end,
        function() return huntQuest(10090, "infernaldianoia", "Eudae") end,
        function()
            return runSteps(10091, {
                { map = "infernaldianoia", monster = "Avatar of Life",
                    item = "Life's Light", qty = 1 },
                { map = "infernaldianoia", monster = "Avatar of Spirits",
                    item = "Spirits' Breath", qty = 1 },
            })
        end,
        function() return huntQuest(10092, "infernaldianoia", "Avatar of Time") end,
        function() return huntQuest(10093, "infernaldianoia", "Eudae") end,
        function() return huntQuest(10094, "infernaldianoia", "Aranx, Nightstar") end,
    }
    for _, step in ipairs(steps) do
        local ok, err = step()
        if not ok then
            print(LABEL .. ": " .. tostring(err))
            return false
        end
    end

    print(LABEL .. ": complete")
    return true
end

M.infernalDianoia = M.main

if IS_MAIN then
    M.main()
end

return M
