--- name: Forge Citrinitas
--- keywords: story, age of ruin, forge citrinitas, forgecitrinitas, clematis

-- Forge Citrinitas, ported from CoreAOR.ForgeCitrinitas.
-- Quests 10725-10736 run in forgecitrinitas, ending at Clematis.
-- Silica Spring is 10735 for members and the Legend version
-- 10736 otherwise, as in Skua. Fights with the equipped class;
-- Skua's Farm and Solo class swaps are not ported.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("ForgeCitrinitas: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ForgeCitrinitas: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ForgeCitrinitas: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ForgeCitrinitas: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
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
        local ok, err = Shared.huntItem(map, need)
        if not ok then
            error("ForgeCitrinitas: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ForgeCitrinitas: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local SILICA_STEPS = {
    { monster = "Clematis", item = "Clematis' Blood Sample", qty = 1 },
    { monster = "Luma Lifeform", item = "Lifeform's Hope", qty = 12 },
    { monster = "Defense Droid", item = "Droid's Battery Acid", qty = 9 },
}

local function run()
    if completedBefore(10736) then
        print("ForgeCitrinitas: already complete")
        return
    end

    killQuest(10725, "forgecitrinitas", {
        { monster = "Citrinitas Elemental", item = "Elemental Plasma", qty = 6 },
    })

    mapItemQuest(10726, "forgecitrinitas", { 15820, 15821 })

    killQuest(10727, "forgecitrinitas", {
        { monster = "Defensive Turret", item = "Turret Scanner", qty = 15 },
    })
    killQuest(10728, "forgecitrinitas", {
        { monster = "Luma Lifeform", item = "Luma Effluvium", qty = 15 },
    })

    mapItemQuest(10729, "forgecitrinitas", { 15822 })

    killQuest(10730, "forgecitrinitas", {
        { monster = "Defense Droid", item = "Droid's Cartridge", qty = 6 },
    })
    killQuest(10731, "forgecitrinitas", {
        { monster = "Citrinitas Match", item = "Match Phenol", qty = 4 },
    })
    killQuest(10732, "forgecitrinitas", {
        { monster = "Luma Lifeform", item = "Luma Dermis", qty = 3 },
    })

    mapItemQuest(10733, "forgecitrinitas", { 15823, 15824, 15825 })

    killQuest(10734, "forgecitrinitas", {
        { monster = "Clematis", item = "Clematis Defeated", qty = 1 },
    })

    if engine.player.upgraded then
        completeQuest(10735, "forgecitrinitas", SILICA_STEPS)
    else
        completeQuest(10736, "forgecitrinitas", SILICA_STEPS)
    end

    print("ForgeCitrinitas: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
