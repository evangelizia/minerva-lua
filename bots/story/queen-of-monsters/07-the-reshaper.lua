--- name: The Reshaper
--- keywords: story, queen of monsters, reshaper, pilgrimage, guardiantree, twistedcavern, kolyaban

-- The Reshaper, ported from CoreQOM.TheReshaper.
-- Quests 5849-5877 run through pilgrimage, guardiantree and the
-- twisted cavern to Kolyaban. Fights with the equipped class;
-- Skua's Solo class swap is not ported. M.reshaper({ terraneMerge =
-- true }) stops after Terrane (6286), as Skua's merge path does.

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

local function huntStep(map, monster, item, qty)
    local ok, err = Shared.huntMonster(map, monster, item, qty)
    if not ok then
        error("Queen of Monsters: hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

local function run(opts)
    opts = opts or {}
    if completedBefore(5877) then
        print("Queen of Monsters: The Reshaper already complete")
        return
    end

    completeQuest(5849, "pilgrimage", {
        { monster = "SpiderWing", item = "Spiderwing Captured", qty = 4 },
        { monster = "Urstrix", item = "Urstrix Captured", qty = 4 },
    })

    killQuest(5850, "pilgrimage", {
        { monster = "Ravenous Parasite", item = "Ravenous Parasites Slain", qty = 7 },
    })
    killQuest(5851, "pilgrimage", {
        { monster = "Extrikiti", item = "Extrikiti Slain", qty = 10 },
    })

    mapItemQuest(5852, "pilgrimage", { 5289, 5288 }, {
        { monster = "Extrikiti", item = "Tuft of Fur", qty = 3 },
        { monster = "Extrikiti", item = "Lucky's Collar", qty = 1 },
    })

    mapItemQuest(5853, "pilgrimage", { 5290, 5291 })

    mapItemQuest(5854, "pilgrimage", { 5292 }, {
        { monster = "Ravenous Parasite", item = "Monsters Slain", qty = 10 },
    })

    killQuest(5855, "pilgrimage", {
        { monster = "Lucky", item = "Lucky Defeated", qty = 1 },
    })

    mapItemQuest(6276, "guardiantree", { 5769 }, {
        { monster = "Blossoming Treeant", item = "Treeant Cuttings", qty = 5 },
    })

    mapItemQuest(6277, "guardiantree", { 5776, 5770 })

    killQuest(6278, "guardiantree", {
        { monster = "Corrupted Zard", item = "Zards Subdued", qty = 8 },
    })

    mapItemQuest(6279, "guardiantree", { 5771 }, {
        { monster = "Seed Spitter", item = "Perfect Seed", qty = 1,
            cell = "r2a", pad = "Bottom" },
    })

    mapItemQuest(6280, "guardiantree", { 5772 })

    killQuest(6281, "guardiantree", {
        { monster = "Blossoming Treeant", item = "Haleflowers", qty = 8 },
    })

    mapItemQuest(6282, "guardiantree", { 5773 }, {
        { monster = "Pollen Cloud", item = "Pollen Clouds Destroyed", qty = 5 },
    })

    completeQuest(6283, "guardiantree", {
        { monster = "Seed Spitter", item = "Life Energy", qty = 8,
            cell = "r8", pad = "Left" },
    })

    mapItemQuest(6284, "guardiantree", { 5774 })

    mapItemQuest(6285, "guardiantree", { 5775 }, {
        { monster = "Myconid", item = "Fungal Spores", qty = 6 },
    })

    completeQuest(6286, "guardiantree", {
        { monster = "Terrane", item = "Terrane Defeated", qty = 1,
            cell = "r12", pad = "Left" },
    })

    if opts.terraneMerge then
        print("Queen of Monsters: The Reshaper complete through Terrane")
        return
    end

    mapItemQuest(5856, "twistedcavern", { 5293 }, {
        { monster = "Extrikiti", item = "Extrikitis Slain", qty = 8 },
    })

    killQuest(5857, "twistedcavern", {
        { monster = "Infesting Swarm", item = "Unharmed Insect", qty = 10 },
    })

    completeQuest(5858, "twistedcavern", {
        { monster = "Fungal Lord", item = "Fungal Lord Slain", qty = 6 },
        { monster = "Seed Stalker", item = "Seed Stalker Slain", qty = 6 },
        { monster = "Seed Stalker", item = "Scrap of Brown Cloth", qty = 1 },
    })

    killQuest(5859, "twistedcavern", {
        { monster = "Seed Stalker", item = "Stalker Stomach", qty = 8 },
    })

    mapItemQuest(5860, "twistedcavern", { 5294 }, {
        { monster = "SpiderWing", item = "Spiderwings Slain", qty = 8 },
    })

    mapItemQuest(5861, "twistedcavern", { 5295 })

    completeQuest(5862, "twistedcavern", {
        { monster = "Urstrix", item = "Urstrix Slain", qty = 6 },
        { monster = "Fungal Lord", item = "Fungal Lord Slain", qty = 4 },
    })

    killQuest(5863, "twistedcavern", {
        { monster = "Wall of Vines", item = "Wall of Vines Slain", qty = 1 },
    })
    killQuest(5864, "twistedcavern", {
        { monster = "Lore Golem", item = "Lore Golem Slain", qty = 1 },
    })

    completeQuest(5866, "brokenwoods", {
        { monster = "Urstrix", item = "Urstrix Dosed", qty = 3 },
        { monster = "SpiderWing", item = "Spiderwing Dosed", qty = 3 },
    })

    if not completedBefore(5867) then
        local q = accept(5867)
        if q then
            huntStep("brightoak", "Hootbear", "Hootbear Feathers", 2)
            huntStep("brokenwoods", "Urstrix", "Urstrix Feathers", 2)
            huntStep("pines", "LeatherWing", "LeatherWing Claws", 2)
            huntStep("brokenwoods", "SpiderWing", "SpiderWing Claws", 2)
            turnIn(q)
        end
    end

    mapItemQuest(5868, "brokenwoods", { 5296, 5297 }, {
        { monster = "Fungal Lord", item = "Fungal Lord Slime", qty = 4 },
    })

    killQuest(5869, "brokenwoods", {
        { monster = "Extrikiti", item = "Extrikiti Goo", qty = 7 },
    })

    completeQuest(5870, "brokenwoods", {
        { monster = "Urstrix", item = "Urstrix Dosed", qty = 3 },
        { monster = "SpiderWing", item = "Spiderwing Dosed", qty = 3 },
    })

    completeQuest(5871, "charredpath", {
        { monster = "Ravenous Parasite", item = "Captured Parasite", qty = 3 },
        { monster = "Plague Spreader", item = "Captured Plague Spreader", qty = 3 },
    })

    if not completedBefore(5872) then
        local q = accept(5872)
        if q then
            if bot.inventory.count(1749) < 25 then
                local ok, err = bot.shop(1100, "embersea"):buyId(1749, 25)
                if not ok then
                    error("Queen of Monsters: could not buy item 1749: "
                        .. tostring(err), 0)
                end
                local spent = 0
                while bot.inventory.count(1749) < 25 and spent < 10000 do
                    spent = spent + bot.wait(250)
                end
            end
            huntStep("arcangrove", "Seed Spitter", "Uncorrupted Spitter Seeds", 3)
            huntStep("poisonforest", "Treeant", "Treeant Berries", 4)
            turnIn(q)
        end
    end

    killQuest(5873, "brokenwoods", {
        { monster = "Hive", item = "Hive Defeated", qty = 1 },
    })

    completeQuest(5874, "kolyaban", {
        { monster = "Poisonous Darkblood", item = "Acolyte's Medallion", qty = 4 },
    })

    killQuest(5876, "kolyaban", {
        { monster = "Twisted Aria", item = "Aria Defeated", qty = 1 },
    })
    killQuest(5877, "kolyaban", {
        { monster = "Kolyaban", item = "Kolyaban Defeated", qty = 1 },
    })

    print("Queen of Monsters: The Reshaper complete")
end

function M.reshaper(opts)
    run(opts)
    return true
end

M.main = function()
    return M.reshaper()
end

if IS_MAIN then
    M.main()
end

return M
