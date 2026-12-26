--- name: Titan Attack
--- keywords: story, titan attack, titanattack, titanstrike, titandrakath, titan drakath, heroic titan

-- Titan Attack, ported from Story/TitanAttack.cs. Quests 8759-8777:
-- the titanattack defenses, then titanstrike, ending at Titan
-- Drakath in titandrakath. The story opens the Titan Strike gear
-- farms (bots/farm/merges/titan-strike), which the Hollowborn
-- Envoy of Chaos chain needs for Titan Drakath. Fights with the
-- equipped class; Skua's Solo/Farm swaps and its EnhanceItem on
-- the Heroic Titan's Greatsword before 8777 are not ported, so
-- bring a solo-capable class for the Titanic bosses.
--
-- Kill quests read their single turn-in item from the quest
-- definition instead of trusting a hardcoded name, as Skua's
-- KillQuest does.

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
        error("TitanAttack: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("TitanAttack: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("TitanAttack: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

-- Send a room's map items until the accepted quest is ready, the
-- way the chaos-lord chapters collect.
local function collectForQuest(q, map, sends)
    local called, arrived = pcall(bot.travel, map)
    if not called then
        return false, tostring(arrived)
    end
    if arrived == false then
        return false, "could not join " .. tostring(map)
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

local function huntSteps(id, map, steps)
    for _, step in ipairs(steps) do
        local ok, err = Shared.huntItem(map, step, { timeout = false })
        if not ok then
            error("TitanAttack: quest " .. id .. " hunt " .. tostring(step.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
end

local function collectStep(id, q, map, sends)
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("TitanAttack: quest " .. id .. " " .. tostring(err), 0)
    end
end

local function killQuest(id, map, monster)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local known, why = q.ensureKnown()
    if not known then
        error("TitanAttack: quest " .. id .. " did not load: " .. tostring(why), 0)
    end
    local data = q.data()
    local need = data and data.turnin and data.turnin[1]
    if not need then
        error("TitanAttack: quest " .. id .. " has no turn-in item", 0)
    end
    local ok, err = Shared.huntMonster(map, monster, need.item_id,
        need.qty or 1, { quest = q, timeout = false })
    if not ok then
        error("TitanAttack: quest " .. id .. " hunt failed: " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(8777) then
        print("TitanAttack: already complete")
        return
    end

    -- Those Who Remain 8759 (collect)
    if not completedBefore(8759) then
        local q = accept(8759)
        if q then
            collectStep(8759, q, "titanattack", { 10345, 10346, 10347, 10348, 10349 })
            turnIn(q)
        end
    end

    -- Who Helps the Healer? 8760
    if not completedBefore(8760) then
        local q = accept(8760)
        if q then
            huntSteps(8760, "titanattack", {
                { monster = "Corrosive Crawler", item = "Crawler Chitin", qty = 5 },
                { monster = "Chaorrupted Bandit", item = "Pilfered Potion", qty = 5 },
            })
            turnIn(q)
        end
    end

    killQuest(8761, "titanattack", "Supply Caravan")

    -- Creature Comforts 8762
    if not completedBefore(8762) then
        local q = accept(8762)
        if q then
            huntSteps(8762, "titanattack", {
                { monster = "Chaos Wyvern", item = "Game Ration", qty = 10 },
                { monster = "Corrosive Crawler", item = "Insect Ration", qty = 10 },
            })
            turnIn(q)
        end
    end

    -- Infernal Investigation 8763
    if not completedBefore(8763) then
        local q = accept(8763)
        if q then
            huntSteps(8763, "titanattack", {
                { monster = "Chaorrupted Bandit", item = "Bandit Beaten", qty = 6 },
                { monster = "AntiTitan Corps", item = "Corps Questioned", qty = 6 },
            })
            turnIn(q)
        end
    end

    -- Another Brick in the Wall 8764
    if not completedBefore(8764) then
        local q = accept(8764)
        if q then
            collectStep(8764, q, "titanattack", { 10350 })
            huntSteps(8764, "titanattack", {
                { monster = "Supply Caravan", item = "Building Brick", qty = 15 },
                { monster = "Corrosive Crawler", item = "Chitin Coating", qty = 8 },
                { monster = "Chaos Dweller", item = "Adhesive Saliva", qty = 7 },
            })
            turnIn(q)
        end
    end

    killQuest(8765, "titanattack", "AntiTitan Corps")

    -- A Fighting Chance 8766
    if not completedBefore(8766) then
        local q = accept(8766)
        if q then
            collectStep(8766, q, "titanattack", { 10351 })
            huntSteps(8766, "titanattack", {
                { monster = "Corrosive Crawler", item = "Sharp Stinger", qty = 8 },
                { monster = "Supply Caravan", item = "Battle Wire", qty = 8 },
            })
            turnIn(q)
        end
    end

    -- Flash of the Titans 8767
    if not completedBefore(8767) then
        local q = accept(8767)
        if q then
            huntSteps(8767, "titanattack", {
                { monster = "Supply Caravan", item = "Shine Powder", qty = 5 },
                { monster = "Supply Caravan", item = "Explosive Casing", qty = 10 },
                { monster = "Chaotic Beholder", item = "Smoke Sac", qty = 5 },
            })
            turnIn(q)
        end
    end

    killQuest(8768, "titanattack", "Corrosive Crawler")

    -- Asset Acquisition 8769
    if not completedBefore(8769) then
        local q = accept(8769)
        if q then
            huntSteps(8769, "titanattack", {
                { monster = "Supply Caravan", item = "Food Crate", qty = 5 },
                { monster = "Supply Caravan", item = "Medicine Vial", qty = 15 },
                { monster = "Chaorrupted Bandit", item = "Bandit Blade", qty = 15 },
            })
            turnIn(q)
        end
    end

    -- Enemy at the Gate 8770 (collect)
    if not completedBefore(8770) then
        local q = accept(8770)
        if q then
            collectStep(8770, q, "titanattack", { 10352 })
            turnIn(q)
        end
    end

    killQuest(8771, "titanattack", "Titanic Vindicator")

    -- Titanic Terror Times Two 8772
    if not completedBefore(8772) then
        local q = accept(8772)
        if q then
            huntSteps(8772, "titanattack", {
                { monster = "Titanic Paladin", item = "Titanic Paladin Felled", qty = 1 },
                { monster = "Titanic DoomKnight", item = "Titanic DoomKnight Felled", qty = 1 },
            })
            turnIn(q)
        end
    end

    killQuest(8773, "titanstrike", "Titanic Paladin")
    killQuest(8774, "titanstrike", "Titanic DoomKnight")
    killQuest(8775, "titanstrike", "Titanic Destroyer")

    -- Topple Some Titans! 8776 (Heroic Titan's Greatsword)
    if not completedBefore(8776) then
        bot.drop.add("Heroic Titan's Greatsword")
        local q = accept(8776)
        if q then
            huntSteps(8776, "titanstrike", {
                { monster = "Titanic Paladin", item = "Paladin Punished", qty = 1 },
                { monster = "Titanic DoomKnight", item = "Doomknight Decimated", qty = 1 },
                { monster = "Titanic Destroyer", item = "Destroyer Destroyed", qty = 1 },
            })
            turnIn(q)
        end
    end

    -- The BIG Finish 8777. Skua enhances the Greatsword first;
    -- that step is not ported.
    killQuest(8777, "titandrakath", "Titan Drakath")
    print("TitanAttack: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
