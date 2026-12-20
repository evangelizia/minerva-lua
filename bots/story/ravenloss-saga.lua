--- name: Ravenloss Saga
--- keywords: story, ravenloss saga, ravenloss, twilightedge, weaver war, chaosweb, arachnomancer

-- Ravenloss Saga, ported from Story/RavenlossSaga.cs: quests 3428-3439 and
-- 3450-3460 on slot 156 (values 1-23), in three acts. Clear Twilight's Edge,
-- cleanse the ten Weaver War towns on their clue items, then read the
-- Ravenloss scrolls and defeat the ChaosWeaver Cleric. The slotless
-- repeatables between the acts (3440-3448, including the 3445 rep farm) are
-- not part of the chain. Turn-in lists are read from the quest data at
-- runtime; quest ids, map item sends and monster names are Skua's. Slot
-- values and turn-ins verified live against the server (getQuests fetch).

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local LABEL = "Ravenloss Saga"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
end

local function turninNeeds(id)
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
    return needs
end

-- A single-monster kill quest: every turn-in item comes from the one
-- monster, the way Skua's KillQuest farms them.
local function killQuest(id, map, monster)
    local steps = {}
    for _, need in ipairs(turninNeeds(id)) do
        steps[#steps + 1] = {
            monster = monster,
            item = need.item,
            qty = need.qty or 1,
        }
    end
    completeQuest(id, map, steps)
end

-- The quest's only turn-in item is handed over by a map pickup: send the
-- room's node until the item lands (the collect step waits for that count).
local function mapItemQuest(id, map, send)
    local needs = turninNeeds(id)
    if #needs ~= 1 then
        error(LABEL .. ": quest " .. id .. " map item quest has "
            .. #needs .. " requirements, expected one", 0)
    end
    completeQuest(id, map, {
        { collect = { { send = send, item = needs[1].item, qty = 1 } } },
    })
end

-- A Weaver War town: the clue map item first, then six of the town
-- monster's slain item in the town's own cell. The drops are cell-specific
-- (the same monster in another town's cell drops nothing for this quest),
-- so the cell is pinned as Skua pins it; the pads are the resolver's
-- placement pads, not Skua's Spawn, which drops the avatar at the cell
-- center clipped into the buildings.
local function weaverWarQuest(id, cell, pad, monster, send)
    local clue, kills
    for _, need in ipairs(turninNeeds(id)) do
        if (need.qty or 1) > 1 then kills = need else clue = need end
    end
    if not clue or not kills then
        error(LABEL .. ": quest " .. id
            .. " does not split into a clue item and a kill item", 0)
    end
    completeQuest(id, "weaverwar", {
        { collect = { { send = send, item = clue.item, qty = 1 } } },
        { cell = cell, pad = pad, monster = monster,
            item = kills.item, qty = kills.qty },
    })
end

local function twilightEdge()
    if completedBefore(3428) then return end
    mapItemQuest(3428, "twilightedge", 2577)
end

local function weaverWar()
    if completedBefore(3439) then return end

    twilightEdge()

    weaverWarQuest(3429, "s1", "Right", "Weaver Queen's Hound", 2578)
    weaverWarQuest(3430, "f1", "Right", "ChaosWeaver Mage", 2579)
    weaverWarQuest(3431, "d1", "Left", "Dread Arysa", 2580)
    weaverWarQuest(3432, "do1", "Left", "Weaver Queen's Hound", 2581)
    weaverWarQuest(3433, "fr1", "Right", "ChaosWeaver Mage", 2582)
    weaverWarQuest(3434, "n1", "Left", "Evolved Dreadspider", 2583)
    weaverWarQuest(3435, "b1", "Right", "Dread Arysa", 2584)
    weaverWarQuest(3436, "g1", "Right", "ChaosWeaver Mage", 2585)
    weaverWarQuest(3437, "sl1", "Right", "ChaosWeaver Mage", 2586)
    weaverWarQuest(3438, "ba1", "Left", "Evolved Dreadspider", 2587)

    killQuest(3439, "twilightedge", "ChaosWeaver Warrior")
end

local function ravenloss()
    if completedBefore(3460) then return end

    weaverWar()

    killQuest(3450, "ravenloss", "ChaosWeaver Magi")
    killQuest(3451, "ravenloss", "ChaosWeaver Knight")
    mapItemQuest(3452, "ravenloss", 2594)
    killQuest(3453, "ravenloss", "Weaver Queen's Hound")
    killQuest(3454, "ravenloss", "ChaosWeaver Knight")
    killQuest(3455, "ravenloss", "ChaosWeaver Knight")
    killQuest(3456, "ravenloss", "ChaosWeaver Magi")
    killQuest(3457, "ravenloss", "ChaosWeaver Magi")
    mapItemQuest(3458, "ravenloss", 2595)
    killQuest(3459, "ravenloss", "Evolved Dreadspider")
    killQuest(3460, "chaosweb", "ChaosWeaver Cleric")
end

local function run()
    if completedBefore(3460) then
        print(LABEL .. ": already complete")
        return true
    end

    twilightEdge()
    weaverWar()
    ravenloss()

    print(LABEL .. ": complete")
    return true
end

M.main = run

if IS_MAIN then
    M.main()
end

return M
