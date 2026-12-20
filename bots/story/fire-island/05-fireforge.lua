--- name: Fireforge
--- keywords: story, fire island, fireforge, firestorm forge, tyndarius tigermaster, flamewing

-- Fireforge, ported from CoreFireIsland.Fireforge. Quests
-- 4216-4226 are the ten rounds plus Flamewing in fireforge,
-- then 4230 against Tyndarius at placement 24, after
-- Phoenixrise. Skua gates this chapter on 4226, which would
-- skip 4230 on a rerun after Flamewing; gating on 4230 lets
-- the finished rounds skip themselves through killQuest.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Phoenixrise = require("bots.story.fire-island.04-phoenixrise")

local LABEL = "Fireforge"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error(LABEL .. ": quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error(LABEL .. ": turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error(LABEL .. ": quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
end

-- A single-monster kill quest: the drop comes from the quest's turn-in
-- definition instead of a hardcoded item name.
local function killQuest(id, map, monster)
    local quest = bot.quest(id)
    local known, why = quest.ensureKnown()
    if not known then
        error(LABEL .. ": quest " .. id .. " did not load: " .. tostring(why), 0)
    end
    local data = quest.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        error(LABEL .. ": quest " .. id .. " has no turn-in requirements", 0)
    end
    local steps = {}
    for _, need in ipairs(needs) do
        steps[#steps + 1] = {
            monster = monster,
            item = need.item,
            qty = need.qty or 1,
        }
    end
    completeQuest(id, map, steps)
end

local function huntMapId(map, mapId, item, qty)
    bot.travel(map)
    local cell
    for id, row in pairs(engine.placements()) do
        if tonumber(id) == mapId then
            cell = row.cell
            break
        end
    end
    if not cell then
        error(LABEL .. ": no placement for monster " .. mapId, 0)
    end
    local ok, err = Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false })
    if not ok then
        error(LABEL .. ": hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

local function run()
    if completedBefore(4230) then
        print(LABEL .. ": already complete")
        return true
    end

    Phoenixrise.main()

    killQuest(4216, "fireforge", "Firestorm Scout")
    killQuest(4217, "fireforge", "Firestorm Soldier")
    killQuest(4218, "fireforge", "Fire Pikeman")
    killQuest(4219, "fireforge", "Firestorm Knight")
    killQuest(4220, "fireforge", "Firestorm Corporal")
    killQuest(4221, "fireforge", "Firestorm Tiger")
    killQuest(4222, "fireforge", "Tiger Cavalry")
    killQuest(4223, "fireforge", "Firestorm Major")
    killQuest(4224, "fireforge", "Blazebinder")
    killQuest(4225, "fireforge", "Firestorm General")
    killQuest(4226, "fireforge", "Flamewing")

    if not completedBefore(4230) then
        local q = accept(4230)
        if q then
            huntMapId("fireforge", 24, "Tyndarius Defeated?", 1)
            turnIn(q)
        end
    end
    print(LABEL .. ": complete")
    return true
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
