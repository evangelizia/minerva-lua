--- name: Nightmare
--- keywords: story, fire island, nightmare, member, memet, fear of clowns, devourax

-- Nightmare (member), ported from CoreFireIsland.Nightmare.
-- Quests 4143-4157 in nightmare against Memet's fears, ending
-- at Devourax. Member only; Skua runs it as a side branch
-- after Brimstone with no chapter prerequisite.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "Nightmare"
local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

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

local function huntQuest(id, map, steps)
    completeQuest(id, map, steps)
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

-- Send the room's map items until the accepted quest has every turn-in item;
-- map rooms hand out several quest items or changed counts. Hunts run first.
local function collectForQuest(q, map, sends)
    local arrived, joinErr = bot.travel(map)
    if arrived == false then
        return false, "could not join " .. tostring(map) .. ": " .. tostring(joinErr)
    end
    if bot.player.map == nil
        or tostring(bot.player.map):lower() ~= tostring(map):lower() then
        return false, "could not join " .. tostring(map)
    end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= MAP_ITEM_TIMEOUT then
            return false, "map items did not arrive in " .. tostring(map)
        end
        local problem = q.turnInProblem()
        for _, send in ipairs(sends) do
            if q.isReady() then return true end
            engine.send("getMapItem", send)
            bot.wait(MAP_ITEM_PACE)
            if q.isReady() or q.turnInProblem() ~= problem then break end
        end
    end
    return true
end

local function mapItemQuest(id, map, sends, hunts)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, need in ipairs(hunts or {}) do
        local ok, err = Shared.huntItem(map, need, { quest = q })
        if not ok then
            error(LABEL .. ": quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error(LABEL .. ": quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(4157) then
        print(LABEL .. ": already complete")
        return true
    end
    if not engine.player.upgraded then
        print(LABEL .. ": member only, skipped")
        return true
    end

    killQuest(4143, "nightmare", "Bobble Clown")
    killQuest(4144, "nightmare", "Crazy Clown")
    killQuest(4145, "nightmare", "Castle Spider")
    huntQuest(4146, "nightmare", {
        { monster = "Wrasp", item = "Grappling Hook", qty = 1 },
        { monster = "Wrasp", item = "Rope", qty = 1 },
    })
    mapItemQuest(4147, "nightmare", { 3262 })
    killQuest(4148, "nightmare", "Germs")
    killQuest(4149, "nightmare", "Needle")
    killQuest(4150, "nightmare", "Broken Toy")
    huntQuest(4151, "nightmare", {
        { monster = "Unearthed Skeleton", item = "Skeleton Deboned", qty = 8 },
        { monster = "Rotfeeder Worm", item = "Rotfeeder squished", qty = 4 },
    })
    killQuest(4152, "nightmare", "Fire Imp")
    killQuest(4153, "nightmare", "Flame Elemental")
    huntQuest(4154, "nightmare", {
        { monster = "Anglerfish", item = "Anglerfish Defeated", qty = 6 },
        { monster = "Merdraconian", item = "Merdraconian Defeated", qty = 6 },
        { monster = "Deep Dweller", item = "Deep Dweller defeated", qty = 1 },
    })
    killQuest(4155, "nightmare", "Unearthed Skeleton")
    killQuest(4156, "nightmare", "Nothing")
    killQuest(4157, "nightmare", "Devourax")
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
