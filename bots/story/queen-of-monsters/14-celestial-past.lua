--- name: Celestial Past
--- keywords: story, queen of monsters, celestial past, extra, celestialpast, azalith faced, 7674, 7681

-- Celestial Past, ported from
-- QueenofMonsters/Extra/CelestialPast.cs: quests 7674-7681 in
-- celestialpast, ending at Azalith Faced (7681), the confront
-- quest that completes by dying to Azalith in r11a (temp item
-- 56077 lands on the death). Infernal Paradise runs this first.
-- Hunt and collect amounts come from the quest definitions at
-- runtime; Skua's EquipClass swaps are not ported, as in the
-- other saga ports, so fights use the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "CelestialPast"

local Shared = require("lib.shared")
local Class = require("lib.class")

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

-- Click the map sends for the turn-in rows the hunts do not cover,
-- then hunt the named rows (Skua's GetMapItem + HuntMonster pairs).
local function collectHuntQuest(id, map, sends, hunts)
    local rows, err = turninRows(id)
    if not rows then return false, err end
    local hunted = {}
    for _, hunt in ipairs(hunts or {}) do hunted[hunt.item] = true end
    local items = {}
    for _, row in ipairs(rows) do
        if not row.name then
            return false, "quest " .. id .. " turn-in item "
                .. tostring(row.id) .. " has no name"
        end
        if not hunted[row.name] then
            items[#items + 1] = { item = row.name, qty = row.qty }
        end
    end
    local steps = {}
    if #items > 0 then
        steps[#steps + 1] = { run = function()
            return Shared.collectSends(map, sends, items,
                { timeout = 180000 })
        end }
    end
    for _, hunt in ipairs(hunts or {}) do
        steps[#steps + 1] = { map = map, monster = hunt.monster,
            item = hunt.item, qty = hunt.qty }
    end
    return runSteps(id, steps)
end

-- Azalith Faced (7681): attack Azalith in r11a until the death
-- grants the confrontation temp item, then turn in. No checkpoint
-- is armed, so a death reports as player_dead and the revive puts
-- us back at spawn to jump in again.
local FACED_ITEM = 56077
local function confrontAzalith()
    bot.checkpoint(nil)
    bot.drop.add(FACED_ITEM)
    local q = bot.quest(7681)
    local function faced()
        return bot.inventory.count(FACED_ITEM, "temp") >= 1
            or q.isCompleted() or Shared.chainCompleted(q)
    end
    -- Basic attacks only, in short bursts: a real rotation out-heals
    -- Azalith and stalemates at full HP, and the confrontation only
    -- triggers when he actually kills us (Skua attacks with "*" and
    -- waits for the temp item). Check between bursts and through the
    -- death wait, when the temp item may appear; a death with 7681
    -- accepted counts as confronted and lets the turn-in judge.
    local spent = 0
    while spent < 600000 do
        if faced() then return true end
        local hp = engine.player.hp
        if hp ~= nil and hp <= 0 then
            while not faced() do
                spent = spent + bot.wait(250)
                local nowHp = engine.player.hp
                if nowHp ~= nil and nowHp > 0 then break end
                if spent >= 600000 then break end
            end
            if faced() then return true end
            return true
        end
        if tostring(bot.cell() or ""):lower() ~= "r11a" then
            bot.travel("celestialpast", "r11a", "Left")
        end
        bot.combat.fight("Azalith", function() return "aa" end,
            { timeout = 10000 })
        spent = spent + bot.wait(500)
    end
    return false, "Azalith Faced never triggered"
end

function M.main()
    if bot.quest(7681).isCompleted() then
        print(LABEL .. ": already complete")
        return true
    end

    local ok, err = runSteps(7674, {
        { map = "celestialpast", monster = "Blessed Deer",
            item = "Leaf of Visibility", qty = 1 },
        { map = "celestialpast", monster = "Blessed Bear",
            item = "Root of Clarity", qty = 1 },
        { map = "celestialpast", monster = "Blessed Centaur",
            item = "Spice of Direction", qty = 1 },
        { map = "celestialpast", monster = "Blessed Hydra",
            item = "Broth", qty = 1 },
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    ok, err = collectHuntQuest(7675, "celestialpast", { 7592 }, {
        { monster = "Blessed Deer", item = "Beasts Cleared", qty = 5 },
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    ok, err = collectHuntQuest(7676, "celestialpast", { 7593 }, {
        { monster = "Blessed Deer", item = "Beasts Defeated", qty = 7 },
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    ok, err = collectHuntQuest(7677, "celestialpast", { 7594 }, {
        { monster = "Blessed Deer", item = "Horn of Blessed Gold", qty = 1 },
        { monster = "Blessed Centaur", item = "Tail of Blessed Centaur", qty = 1 },
        { monster = "Blessed Hydra", item = "Blessed Green Water", qty = 1 },
        { monster = "Blessed Bear", item = "Blessed Bear Claw", qty = 1 },
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    ok, err = collectHuntQuest(7678, "celestialpast", { 7595 }, {
        { monster = "Well Guardian", item = "Well Guardian Defeated", qty = 1 },
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    ok, err = huntQuest(7679, "celestialpast", "Infernal Soldier")
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    ok, err = huntQuest(7680, "celestialpast", "Infernal Soldier")
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    ok, err = runSteps(7681, {
        { run = confrontAzalith },
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        return false
    end

    print(LABEL .. ": complete")
    return true
end

M.celestialPast = M.main

if IS_MAIN then
    M.main()
end

return M
