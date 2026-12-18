--- name: Ruined Crown
--- keywords: story, shadows of war, ruined crown, warlic, cemaros

-- Ruined Crown, ported from CoreSoW.RuinedCrown.
-- Quests 8778-8788 scout the ruined crown fortress and face
-- Calamitous Warlic.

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
        error("RuinedCrown: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("RuinedCrown: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("RuinedCrown: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("RuinedCrown: " .. tostring(err), 0) end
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
            error("RuinedCrown: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("RuinedCrown: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




local function run()
    if completedBefore(8787) then
        print("RuinedCrown: already complete")
        return
    end

    mapItemQuest(8778, "ruinedcrown", { 10380, 10382, 10383 })
    killQuest(8779, "ruinedcrown", {
        { monster = "Mana-Burdened Knight", item = "Busted Helmet", qty = 7 },
        { monster = "Mana-Burdened Minion", item = "Brittle Bone", qty = 7 },
    })
    mapItemQuest(8780, "ruinedcrown", { 10384 })
    killQuest(8781, "ruinedcrown", {
        { monster = "Mana-Burdened Mage", item = "Singed Robe", qty = 8 },
    })
    killQuest(8782, "ruinedcrown", {
        { monster = "Mana-Burdened Knight", item = "Swordhaven Crest", qty = 7 },
        { monster = "Mana-Burdened Minion", item = "Shadowscythe Crest", qty = 7 },
    })
    mapItemQuest(8784, "ruinedcrown", { 10385 })
    killQuest(8783, "ruinedcrown", {
        { monster = "Frenzied Mana", item = "Frenzied Mana Dispelled", qty = 8 },
    })
    killQuest(8785, "ruinedcrown", {
        { monster = "Mana-Burdened Mage", item = "Mana-infused Bone Piece", qty = 8 },
    })
    mapItemQuest(8786, "ruinedcrown", { 10386 }, {
        { monster = "Frenzied Mana", item = "Frienzied Mana Cleared", qty = 6 },
    })
    killQuest(8787, "ruinedcrown", {
        { monster = "Calamitous Warlic", item = "Defeat Calamitous Warlic", qty = 1 },
    })
    killQuest(8788, "ruinedcrown", {
        { monster = "Frenzied Mana", item = "Mana Residue", qty = 8 },
        { monster = "Mana-Burdened Mage", item = "Mage's Blood Sample", qty = 8 },
        { monster = "Calamitous Warlic", item = "Warlic's Favor", qty = 1 },
    })
    print("RuinedCrown: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
