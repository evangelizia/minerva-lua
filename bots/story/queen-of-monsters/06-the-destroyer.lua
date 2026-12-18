--- name: The Destroyer
--- keywords: story, queen of monsters, destroyer, therift, charredpath, underglade, extriki

-- The Destroyer, ported from CoreQOM.TheDestroyer.
-- Quests 5791-5847 run through therift and charredpath into the
-- underglade, ending at Extriki. Fights with the equipped class;
-- Skua's Solo class swap is not ported.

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

local function run()
    if completedBefore(5847) then
        print("Queen of Monsters: The Destroyer already complete")
        return
    end

    mapItemQuest(5791, "therift", { 5228 })
    mapItemQuest(5803, "charredpath", { 5248 })

    mapItemQuest(5804, "crashsite", { 5249 }, {
        { monster = "Dwakel Warrior", item = "Purified Xenon", qty = 6 },
    })

    mapItemQuest(5805, "charredpath", { 5256 }, {
        { monster = "Noxious Fumes", item = "Noxious Fumes Eradicated", qty = 7,
            cell = "r3", pad = "Left" },
        { monster = "Toxic Bile", item = "Toxic Bile Eradicated", qty = 5,
            cell = "r3", pad = "Left" },
    })

    mapItemQuest(5806, "charredpath", { 5250 }, {
        { monster = "Ragewing", item = "Monster Stilled", qty = 7 },
    })

    mapItemQuest(5807, "charredpath", { 5251 }, {
        { monster = "Toxic Treeant", item = "Treeant Felled", qty = 6 },
    })

    killQuest(5808, "charredpath", {
        { monster = "Infected Hare", item = "Infected Tissue", qty = 8 },
    })

    mapItemQuest(5809, "charredpath", { 5252 }, {
        { monster = "Plague Spreader", item = "Plague Spreaders Slain", qty = 7 },
    })

    mapItemQuest(5810, "charredpath", { 5255 })

    mapItemQuest(5811, "therift", { 5253 }, {
        { monster = "Mana Chest", item = "Mana Bomb", qty = 8 },
    })

    killQuest(5812, "charredpath", {
        { monster = "Toxic Wisteria", item = "Toxic Wisteria Defeated", qty = 1 },
    })

    mapItemQuest(5813, "charredpath", { 5254 })

    completeQuest(5819, "charredpath", {
        { monster = "Noxious Fumes", item = "Toxin Destroyed", qty = 10 },
    })

    killQuest(5820, "charredpath", {
        { monster = "Plague Spreader", item = "Plague Crystal", qty = 8 },
    })
    killQuest(5821, "charredpath", {
        { monster = "Infected Hare", item = "Infected Growth", qty = 8 },
    })
    killQuest(5822, "farm", {
        { monster = "Treeant", item = "Sturdy Wood", qty = 8 },
    })

    completeQuest(5823, "baconcat", {
        { monster = "Litter Elemental", item = 'Absorbent "Sand"', qty = 8,
            cell = "r8", pad = "Left" },
    })

    killQuest(5824, "charredpath", {
        { monster = "Zognax", item = "Zognax Defeated", qty = 1 },
    })

    killQuest(5830, "charredpath", {
        { monster = "Ravenous Parasite", item = "Strong Gauze", qty = 5 },
    })

    completeQuest(5831, "skytower", {
        { monster = "Sunstone", item = "Sunstone", qty = 3,
            cell = "r3", pad = "Bottom" },
        { monster = "Moonstone", item = "Moonstone", qty = 3,
            cell = "r3", pad = "Bottom" },
        { monster = "Star Sapphire", item = "Star Sapphire", qty = 3,
            cell = "r3", pad = "Bottom" },
    })

    killQuest(5832, "sewerpink", {
        { monster = "Cutie Grumbley", item = "Plushy Grumbley", qty = 1 },
    })

    if not completedBefore(5833) then
        local q = accept(5833)
        if q then
            if bot.inventory.count("Black Metal Cold Brew") < 1 then
                bot.drop.add("Black Metal Cold Brew")
                completeQuest(5834, "therift", {
                    { monster = "Mana Chest", item = "Liquid Mana", qty = 4 },
                    { monster = "Ravenous Parasite", item = 'Parasite "Spice"', qty = 4 },
                })
            end
            turnIn(q)
        end
    end

    mapItemQuest(5835, "charredpath", { 5270 })

    killQuest(5836, "charredpath", {
        { monster = "Pustulisk", item = "Poison Goop", qty = 1 },
    })

    mapItemQuest(5837, "underglade", { 5271 })

    completeQuest(5838, "underglade", {
        { monster = "Tree Nymph", item = "Tree Nymph", qty = 5 },
        { monster = "Forest Spirit", item = "Forest Spirit", qty = 5 },
    })

    killQuest(5839, "underglade", {
        { monster = "Slime Spore", item = "Grove Spore", qty = 9 },
    })

    mapItemQuest(5840, "underglade", { 5272 }, {
        { monster = "Forest Spirit", item = "Essence of Nature", qty = 8 },
    })

    killQuest(5841, "underglade", {
        { monster = "Blackened Earth", item = "Blackened Earth Removed", qty = 1 },
    })
    killQuest(5842, "underglade", {
        { monster = "Luminous Fungus", item = "Luminous Fungus", qty = 6 },
    })

    mapItemQuest(5843, "underglade", { 5273 }, {
        { monster = "Forest Spirit", item = "Elemental Earth", qty = 6 },
    })

    killQuest(5844, "underglade", {
        { monster = "Twisted Goblin", item = "Twisted Goblin Defeated", qty = 8 },
    })
    killQuest(5845, "underglade", {
        { monster = "Gemstone Elemental", item = "Gleaming Gem", qty = 1 },
    })
    killQuest(5846, "underglade", {
        { monster = "Lunamoss", item = "Heart of the Glade", qty = 1 },
    })

    killQuest(5847, "extriki", {
        { monster = "Extriki", item = "Extriki Defeated", qty = 1 },
    })

    print("Queen of Monsters: The Destroyer complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
