--- name: Tower of Doom
--- keywords: tower of doom, towerofdoom, story, zoshi, dread klunk, dread arradia, dread moganth, dread kathool, creel, dread terror, dread warrior, dread avatar, dread fang, slugbutter
--- input[End at floor]: number, 10

-- Tower of Doom story, ported from Story/TowerOfDoom.cs: quests
-- 3475-3484 (chain slot 159, one per floor) fought in r10 of
-- towerofdoom through towerofdoom10, in floor order. Each floor
-- moves slot 159 to its quest value first (Skua's UpdateQuest, which
-- is also what opens the floor map), then the boss is fought and the
-- quest turned in. Items and quantities come from the quest
-- definitions. Fights with the equipped class; Skua's Solo class
-- swap is not ported, so bring a solo-capable class for the higher
-- floors.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local LABEL = "TowerOfDoom"

local FLOORS = {
    { floor = 1, id = 3475, map = "towerofdoom", monster = "Dread Klunk" },
    { floor = 2, id = 3476, map = "towerofdoom2", monster = "Dread Arradia" },
    { floor = 3, id = 3477, map = "towerofdoom3", monster = "Dread Moganth" },
    { floor = 4, id = 3478, map = "towerofdoom4", monster = "Dread Kathool" },
    { floor = 5, id = 3479, map = "towerofdoom5", monster = "Creel" },
    { floor = 6, id = 3480, map = "towerofdoom6", monster = "Dread Terror" },
    { floor = 7, id = 3481, map = "towerofdoom7", monster = "Dread Warrior" },
    { floor = 8, id = 3482, map = "towerofdoom8", monster = "Dread Avatar" },
    { floor = 9, id = 3483, map = "towerofdoom9", monster = "Dread Fang" },
    { floor = 10, id = 3484, map = "towerofdoom10", monster = "Slugbutter" },
}

local function runFloor(entry)
    local q = bot.quest(entry.id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. entry.id .. " did not load: " .. tostring(why)
    end
    if Shared.chainCompleted(q) then
        print(LABEL .. ": floor " .. entry.floor .. " (" .. entry.monster
            .. ") already complete")
        return true
    end
    local _, updateErr = Shared.updateChain(entry.id)
    if updateErr then
        print(LABEL .. ": " .. tostring(updateErr))
    end
    print(LABEL .. ": floor " .. entry.floor .. "/" .. #FLOORS .. " "
        .. entry.monster .. " (quest " .. entry.id .. ")")
    local data = q.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        return false, "quest " .. entry.id .. " has no turn-in requirements"
    end
    local steps = {}
    for _, need in ipairs(needs) do
        steps[#steps + 1] = {
            map = entry.map, cell = "r10", pad = "Left",
            monster = entry.monster, item = need.item, qty = need.qty or 1,
        }
    end
    -- skipCompleted is false because updateChain just moved slot 159 to
    -- this quest's own value, which reads as chain-complete; the fight
    -- and turn-in still have to happen.
    return Class.runQuest(entry.id, steps, { skipCompleted = false })
end

-- Runs the tower in floor order through the given floor (default 10),
-- the way Skua's TowerProgress does.
function M.towerProgress(floor)
    floor = math.floor(tonumber(floor or 10) or 0)
    if FLOORS[floor] == nil then
        print(LABEL .. ": no tower floor " .. tostring(floor))
        return false
    end
    for index = 1, floor do
        local ok, err = runFloor(FLOORS[index])
        if not ok then
            print(LABEL .. ": " .. tostring(err))
            print(LABEL .. ": not complete")
            return false
        end
    end
    print(LABEL .. ": complete through floor " .. floor)
    return true
end

-- opts.floor ends the run at that floor; otherwise the End at floor
-- input (default 10) decides.
function M.main(opts)
    opts = opts or {}
    local floor = opts.floor
    if floor == nil then floor = MINERVA.inputs["End at floor"] end
    return M.towerProgress(floor)
end

if IS_MAIN then
    M.main()
end

return M
