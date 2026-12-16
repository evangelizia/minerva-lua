--- name: Escherion
--- keywords: story, chaos, escherion, chiral valley, 13 lords of chaos

-- Escherion, the first Lord of Chaos, ported from Core13LoC.Escherion.
-- Quests 245-272 run in order, ending with quest 272 and the Escherion fight
-- under the shared boss rules.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local BOSS_TIMEOUT = 600000

-- A chain quest is done once its slot has reached the quest's own value.
local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Escherion: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q, wait_rewards)
    local ok, err = Shared.turnIn(q, { wait_rewards = wait_rewards })
    if not ok then
        error("Escherion: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
end

local function killQuest(id, map, items)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, need in ipairs(items) do
        local ok, err = bot.hunt(need.item, need.qty, { map = map, monster = need.monster })
        if not ok then
            error("Escherion: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    turnIn(q)
end

local function mapQuest(id, map, items)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local collected, err = Shared.collectMapItems(map, items)
    if not collected then
        error("Escherion: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

-- Quest 272: Escherion is invulnerable while the Staff of Inversion stands,
-- so the shared boss rules handle the staff and the kill is repeated until the
-- temporary quest item lands.
local function defeatEscherion()
    if completedBefore(272) then return end
    local q = accept(272)
    if not q then return end
    bot.combat.rules("Escherion", "rules.escherion")
    if not bot.travel("escherion", "Boss", "Left") then
        error("Escherion: could not reach escherion Boss", 0)
    end
    bot.checkpoint()
    bot.drop.add("Defeated Escherion")
    local started = engine.now()
    while bot.inventory.count("Defeated Escherion") < 1 do
        local remaining = BOSS_TIMEOUT - (engine.now() - started)
        if remaining <= 0 then
            error("Escherion: Defeated Escherion did not arrive", 0)
        end
        engine.waitUntil(function() return bot.monster("Escherion") ~= nil end, 15000)
        local result = bot.kill("Escherion", { timeout = remaining })
        if result ~= "killed" then
            error("Escherion: Escherion fight ended: " .. tostring(result), 0)
        end
        bot.drop.pickup({ "Defeated Escherion" })
        Shared.waitFor("Defeated Escherion", 1, { timeout = 5000 })
    end
    turnIn(q)
end

local function run()
    if completedBefore(272) then
        print("Escherion: already complete")
        return
    end

    killQuest(245, "mobius", {
        { monster = "Chaos Sp-Eye", item = "Eyeball Wings", qty = 5 },
    })
    mapQuest(246, "mobius", {
        { send = 42, item = "Mobius Survivor", qty = 5 },
    })
    killQuest(247, "mobius", {
        { monster = "Fire Imp", item = "Imp Tooth", qty = 5 },
    })
    mapQuest(260, "mobius", {
        { send = 44, item = "Tower Info", qty = 1 },
    })
    killQuest(248, "mobius", {
        { monster = "Cyclops Raider", item = "Cyclops Contact Lenses", qty = 5 },
    })
    killQuest(249, "mobius", {
        { monster = "Slugfit", item = "Slugfit Scalp", qty = 1 },
    })
    killQuest(250, "faerie", {
        { monster = "Chainsaw Sneevil", item = "Sneevil Chainsaw", qty = 6 },
    })
    mapQuest(251, "faerie", {
        { send = 43, item = "Dew Drop", qty = 7 },
    })
    killQuest(252, "faerie", {
        { monster = "Chainsaw Sneevil", item = "Healing Jar", qty = 1 },
    })
    killQuest(255, "faerie", {
        { monster = "Cyclops Warlord", item = "Warlord's Beard", qty = 1 },
    })
    killQuest(256, "faerie", {
        { monster = "Aracara", item = "Runed Relic", qty = 1 },
    })
    killQuest(257, "cornelis", {
        { monster = "Gargoyle", item = "Gargoyle Chips", qty = 8 },
    })
    mapQuest(261, "cornelis", {
        { send = 45, item = "Teleport Info", qty = 1 },
    })
    killQuest(258, "cornelis", {
        { monster = "Gargoyle", item = "Blue Gems", qty = 10 },
    })
    mapQuest(262, "cornelis", {
        { send = 46, item = "Golem Sketch", qty = 1 },
    })
    killQuest(259, "cornelis", {
        { monster = "Stone Golem", item = "Golem Arm", qty = 1 },
    })
    mapQuest(263, "cornelis", {
        { send = 47, item = "History Book", qty = 1 },
    })
    mapQuest(266, "mobius", {
        { send = 48, item = "Puzzle Complete", qty = 1 },
    })
    mapQuest(267, "mobius", {
        { send = 49, item = "Teleporter Info", qty = 1 },
    })
    killQuest(264, "mobius", {
        { monster = "Cyclops Raider", item = "Cloth Scraps", qty = 8 },
    })
    killQuest(265, "faerie", {
        { monster = "Chainsaw Sneevil", item = "Cardboard Box", qty = 4 },
    })
    killQuest(268, "relativity", {
        { monster = "Cyclops Raider", item = "Cyclops Door Key", qty = 1 },
    })
    killQuest(269, "relativity", {
        { monster = "Fire Imp", item = "Imp Door Key", qty = 6 },
    })
    killQuest(270, "relativity", {
        { monster = "Head Gargoyle", item = "Gargoyle Door Key", qty = 1 },
    })
    mapQuest(271, "hydra", {
        { send = 50, item = "Rune Shard Alepha", qty = 1 },
        { send = 51, item = "Rune Shard Betalin", qty = 1 },
        { send = 52, item = "Rune Shard Gamilo", qty = 1 },
    })
    defeatEscherion()
    print("Escherion: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
