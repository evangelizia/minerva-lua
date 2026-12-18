--- name: Alteon
--- keywords: story, chaos, alteon, swordhaven, archives, 13 lords of chaos

-- Alteon, the twelfth Lord of Chaos, ported from Core13LoC.Alteon.
-- Quests 3077-3160 run through the Archives, Armory, Ceremony, Chaos Altar
-- and Swordhaven Falls.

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
        error("Alteon: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Alteon: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Alteon: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Alteon: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

-- Send the room's map items until the accepted quest has every turn-in item;
-- map rooms hand out several quest items or changed counts. Hunts run first.
-- With partial, stop once a full sweep grants nothing new; the quest still
-- needs items from the next map.
local function collectForQuest(q, map, sends, partial)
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
        local progressed = false
        for _, send in ipairs(sends) do
            if q.isReady() then return true end
            engine.send("getMapItem", send)
            bot.wait(MAP_ITEM_PACE)
            if q.isReady() then return true end
            if q.turnInProblem() ~= problem then
                progressed = true
                problem = q.turnInProblem()
                if not partial then break end
            end
        end
        if partial and not progressed then return true end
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
            error("Alteon: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Alteon: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

-- Steps across maps, in order: { map = ..., collect = { sends } } collects
-- map items, anything else is a hunt need on its own map.
local function questSteps(id, steps)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, step in ipairs(steps) do
        if step.collect then
            local ok, err = collectForQuest(q, step.map, step.collect, true)
            if not ok then
                error("Alteon: quest " .. id .. " " .. tostring(err), 0)
            end
        else
            local ok, err = Shared.huntItem(step.map, step)
            if not ok then
                error("Alteon: quest " .. id .. " hunt " .. tostring(step.item)
                    .. " failed: " .. tostring(err), 0)
            end
        end
    end
    turnIn(q)
end

local function run()
    if completedBefore(3160) then
        print("Alteon: already complete")
        return
    end

    killQuest(3077, "archives", {
        { monster = "Chaos Bandit", item = "Bandit Mask", qty = 6 },
    })
    killQuest(3078, "archives", {
        { monster = "Camouflaged Sp-eye", item = "Unpopped Eyeball", qty = 4 },
    })
    killQuest(3079, "archives", {
        { monster = "Chaos Bandit", item = "Clump of Tentacles", qty = 3 },
        { monster = "Camouflaged Sp-eye", item = "Chaorrupted Humor", qty = 3 },
    })
    mapItemQuest(3080, "archives", { 1937 }, {
        { monster = "Chaos Bandit", item = "Reeking Clue", qty = 6 },
    })
    killQuest(3081, "archives", {
        { monster = "Chaos Rat", item = "Infected Rat", qty = 7 },
    })
    killQuest(3082, "archives", {
        { monster = "Chaos Spider", item = "Spider Slain", qty = 8 },
    })
    killQuest(3083, "archives", {
        { monster = "Chaos Rat", item = "Intact Rat Brain", qty = 5 },
        { monster = "Chaos Spider", item = "Vial of Ichor", qty = 5 },
    })
    killQuest(3084, "archives", {
        { monster = "Sludgelord", item = "Sludgy Core", qty = 1 },
    })

    killQuest(3094, "armory", {
        { monster = "Chaorrupted Prisoner", item = "Prisoner Defeated", qty = 10 },
    })
    mapItemQuest(3095, "armory", { 1956 }, {
        { monster = "Chaorrupted Prisoner", item = "Weapon Recovered", qty = 4 },
    })
    killQuest(3096, "armory", {
        { monster = "Chaos Drifter", item = "Chaos Goo", qty = 6 },
    })
    killQuest(3089, "armory", {
        { monster = "Chaorrupted Prisoner", item = "Sharp Axe", qty = 3 },
    })
    killQuest(3090, "armory", {
        { monster = "Chaos Mage", item = "Frozen Charm", qty = 3 },
    })
    killQuest(3091, "armory", {
        { monster = "Chaos Mage", item = "Flaming Charm", qty = 3 },
    })
    mapItemQuest(3092, "armory", { 1957 })
    killQuest(3093, "armory", {
        { monster = "Chaos General", item = "Chaos General Defeated", qty = 1 },
    })

    killQuest(3120, "ceremony", {
        { monster = "Chaos Invader", item = "Stolen Invitation", qty = 8 },
    })
    questSteps(3121, {
        { map = "yulgar", collect = { 2108, 2109, 2110 } },
        { map = "archives", collect = { 2111 } },
        { map = "swordhaven", collect = { 2112, 2113, 2114, 2115 } },
    })
    mapItemQuest(3122, "swordhaven", { 2116 })
    killQuest(3123, "mafic", {
        { monster = "Living Fire", item = "Burning Coal Brazier", qty = 1 },
    })
    killQuest(3124, "ceremony", {
        { monster = "Chaos Invader", item = "Invader Outvited", qty = 12 },
    })
    mapItemQuest(3125, "ceremony", { 2118 })
    mapItemQuest(3126, "ceremony", { 2119 }, {
        { monster = "Chaos Invader", item = "Invaders Defeated", qty = 8 },
    })
    killQuest(3127, "ceremony", {
        { monster = "Chaos Justicar", item = "Justicar Defeated", qty = 1 },
    })

    mapItemQuest(3133, "chaosaltar", { 2127 })
    killQuest(3134, "chaosaltar", {
        { monster = "Princess Thrall", item = "Princess Thrall Defeated", qty = 1 },
    })
    killQuest(3158, "castleroof", {
        { monster = "Chaos Dragon", item = "Chaos Dragon Slain", qty = 1 },
    })
    mapItemQuest(3159, "swordhavenfalls", { 2158 })
    killQuest(3160, "swordhavenfalls", {
        { monster = "Chaos Lord Alteon", item = "Chaos Lord Alteon Slain", qty = 1 },
    })
    print("Alteon: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
