--- name: The Queen's Secrets
--- keywords: story, queen of monsters, queens secrets, transformation, downbelow, anka

-- The Queen's Secrets, ported from CoreQOM.TheQueensSecrets.
-- Quests 8083-8107 run through transformation and downbelow,
-- ending at Anka. Fights with the equipped class; Skua's Solo and
-- Farm class swaps are not ported. M.queensSecrets({ deepTunnelMerge
-- = true }) stops after the Queen (8094), as Skua's merge path does.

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
        error("Queen of Monsters: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("Queen of Monsters: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Queen of Monsters: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Queen of Monsters: " .. tostring(err), 0) end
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
            error("Queen of Monsters: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Queen of Monsters: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run(opts)
    opts = opts or {}
    if completedBefore(8107) then
        print("Queen of Monsters: The Queen's Secrets already complete")
        return
    end

    killQuest(8083, "transformation", {
        { monster = "Monstrite", item = "Monstrite Sample", qty = 10 },
    })
    killQuest(8084, "transformation", {
        { monster = "Chaos Spitter", item = "Fresh Cutting", qty = 8 },
    })
    killQuest(8085, "transformation", {
        { monster = "Tentastrike", item = "Captured Insect", qty = 10 },
    })
    killQuest(8086, "transformation", {
        { monster = "Tentaflame", item = "Still-Burning Flame", qty = 12 },
    })
    killQuest(8087, "transformation", {
        { monster = "Chaos Spitter", item = "Spitterseed", qty = 8 },
    })

    completeQuest(8088, "transformation", {
        { monster = "Monstrite", item = "Mortar Stone", qty = 1 },
        { monster = "Monstrite", item = "Pestle Stone", qty = 1 },
    })

    mapItemQuest(8089, "transformation", { 8435, 8436, 8437 })

    killQuest(8090, "transformation", {
        { monster = "Deep Tunneler", item = "Queen's Tribute", qty = 13 },
    })
    killQuest(8091, "transformation", {
        { monster = "Monstrite", item = "Monstrite Sample", qty = 8 },
    })

    completeQuest(8092, "transformation", {
        { monster = "Tentastrike", item = "Acid Venom", qty = 5 },
        { monster = "Deep Tunneler", item = "Sharpest Fang", qty = 1 },
    })

    killQuest(8093, "transformation", {
        { monster = "Eldritch Abomination", item = "The Biggest Tribute", qty = 1 },
    })
    killQuest(8094, "transformation", {
        { monster = "Queen of Monsters", item = "Queen Tamed", qty = 1 },
    })

    if opts.deepTunnelMerge then
        print("Queen of Monsters: The Queen's Secrets complete through the Queen")
        return
    end

    killQuest(8096, "downbelow", {
        { monster = "Earthwyrm", item = "Earthwyrm Slain", qty = 4 },
    })
    killQuest(8097, "downbelow", {
        { monster = "Rumbling Rubble", item = "The Trail", qty = 7 },
    })

    mapItemQuest(8098, "downbelow", { 8491 }, {
        { monster = "Monstrous Flame", item = "Monstrous Flame", qty = 5 },
    })
    mapItemQuest(8099, "downbelow", { 8492 }, {
        { monster = "Earthwyrm", item = "Monster Slain", qty = 8 },
    })

    killQuest(8100, "downbelow", {
        { monster = "Tentarachnid", item = "Tentarachnid Slain", qty = 4 },
    })
    killQuest(8101, "downbelow", {
        { monster = "Creeping Shadow", item = "Darkness Destroyed", qty = 6 },
    })

    mapItemQuest(8102, "downbelow", { 8493 }, {
        { monster = "Creeping Shadow", item = "Monster Slain", qty = 6 },
    })

    killQuest(8103, "downbelow", {
        { monster = "Guardian Golem", item = "Guardian Golem Defeated", qty = 1 },
    })

    mapItemQuest(8104, "downbelow", { 8494 }, {
        { monster = "Living Rage", item = "Hidden Hope", qty = 5 },
    })
    mapItemQuest(8105, "downbelow", { 8495 }, {
        { monster = "Living Rage", item = "Monsters Slain", qty = 9 },
    })

    killQuest(8106, "downbelow", {
        { monster = "Anka", item = "The Queen's Heart", qty = 1 },
    })

    if not completedBefore(8107) then
        local q = accept(8107)
        if q then
            bot.drop.add("Anka's Followers Slain")
            local ok, err = Shared.huntInCell("downbelow", "Enter", "Spawn",
                "Earthwyrm", "Anka's Followers Slain", 1000, { timeout = false })
            if not ok then
                error("Queen of Monsters: quest 8107 hunt failed: " .. tostring(err), 0)
            end
            ok, err = Shared.huntMonster("downbelow", "Anka", "Soul of Vengeance", 25)
            if not ok then
                error("Queen of Monsters: quest 8107 hunt failed: " .. tostring(err), 0)
            end
            turnIn(q)
        end
    end

    print("Queen of Monsters: The Queen's Secrets complete")
end

function M.queensSecrets(opts)
    run(opts)
    return true
end

M.main = function()
    return M.queensSecrets()
end

if IS_MAIN then
    M.main()
end

return M
