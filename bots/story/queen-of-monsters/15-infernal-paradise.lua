--- name: Infernal Paradise
--- keywords: story, queen of monsters, infernal paradise, extra, infernalparadise, aranx, 10073, 10081

-- Infernal Paradise, ported from
-- QueenofMonsters/Extra/InfernalParadise.cs: quests 10073-10081
-- in infernalparadise. Celestial Past runs first, the way Skua
-- calls it. Hunt and collect amounts come from the quest
-- definitions at runtime; Skua's EquipClass swaps are not
-- ported, as in the other saga ports, so fights use the
-- equipped class (bring solo-capable classes for the bosses).

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "InfernalParadise"

local Shared = require("lib.shared")
local Class = require("lib.class")
local CelestialPast = require("bots.story.queen-of-monsters.14-celestial-past")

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
    if bot.quest(10081).isCompleted() then
        print(LABEL .. ": already complete")
        return true
    end

    if not CelestialPast.main() then
        print(LABEL .. ": Celestial Past did not complete")
        return false
    end

    local steps = {
        function() return huntQuest(10073, "infernalparadise", "Infernal Mage") end,
        function() return collectQuest(10074, "infernalparadise", { 14158 }) end,
        function() return huntQuest(10075, "infernalparadise", "Infernal Malxas") end,
        function() return huntQuest(10076, "infernalparadise", "Infernal Knight") end,
        function() return collectQuest(10077, "infernalparadise", { 14159 }) end,
        function()
            return runSteps(10078, {
                { map = "infernalparadise", monster = "Akh-a",
                    item = "Akh-a's Halo", qty = 1 },
                { map = "infernalparadise", monster = "Maah-na",
                    item = "Maah-na's Halo", qty = 1 },
            })
        end,
        function() return collectQuest(10079, "infernalparadise", { 14160 }) end,
        function() return huntQuest(10080, "infernalparadise", "Infernal Mage") end,
        function() return huntQuest(10083, "infernalparadise", "Infernal Knight") end,
        function() return huntQuest(10081, "infernalparadise", "Azalith") end,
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

M.infernalParadise = M.main

if IS_MAIN then
    M.main()
end

return M
