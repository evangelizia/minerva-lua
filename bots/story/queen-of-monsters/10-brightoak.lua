--- name: Brightoak
--- keywords: story, queen of monsters, brightoak, bright oak, elfhame, rivensylth, darkheart, gaiazor, ravinos, aven greywhorl, aelfred
--- select[Stop at]: Full story, Rep unlock

-- Brightoak, ported from Story/QueenofMonsters/Extra/BrightOak.cs.
-- The Ælfred (4637-4644) and Aven Greywhorl (4466, 4659-4668) chains
-- open Elfhame; Flix, Lapis and Ravinos Brightglade carry on through
-- Darkheart and Gaiazor to 4810. Fights with the equipped class;
-- Skua's Solo/Farm swaps and its whitemap potion reset are not
-- ported. M.brightoak({ repFarm = true }) stops after 4666, leaving
-- quest 4667 for the rep farm, as Skua's rep path does.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local SparrowsBlood = require("bots.dailies.sparrows-blood")

local LABEL = "Brightoak"
local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local TEMP_OWL = 32057
local WATER_SHOP = 245
local WATER_OF_LIFE = 6649
local POTION = "Restoration of Nature Potion"
local ELIXIR = "Paddylump's Elixir"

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
        temp = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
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
        local ok, err = Shared.huntItem(map, need, { temp = true })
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

local function huntStep(map, monster, item, qty)
    local ok, err = Shared.huntMonster(map, monster, item, qty, { temp = true })
    if not ok then
        error(LABEL .. ": hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

local function huntCellStep(map, cell, pad, monster, item, qty)
    local ok, err = Shared.huntInCell(map, cell, pad, monster, item, qty,
        { temp = true })
    if not ok then
        error(LABEL .. ": hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

-- Rivensylth's upper paths only open for the Temp Owl spirit animal:
-- take map item 3935 in the room and equip the armor it grants (32057).
local function equipTempOwl()
    for _, row in pairs(engine.inventory.equipped or {}) do
        if row.item_id == TEMP_OWL then return end
    end
    if bot.inventory.count(TEMP_OWL) < 1 then
        local arrived, joinErr = bot.travel("rivensylth")
        if arrived == false then
            error(LABEL .. ": could not join rivensylth: " .. tostring(joinErr), 0)
        end
        engine.send("getMapItem", 3935)
        bot.wait(1000)
        if not Shared.waitFor(TEMP_OWL, 1, { timeout = 20000 }) then
            error(LABEL .. ": Temp Owl did not arrive in rivensylth", 0)
        end
    end
    local ok, err = bot.inventory.equip(TEMP_OWL)
    if not ok then
        error(LABEL .. ": Temp Owl did not equip: " .. tostring(err), 0)
    end
end

local function buyWaterOfLife()
    if bot.inventory.count(WATER_OF_LIFE) >= 1 then return end
    local ok, err = bot.shop(WATER_SHOP, "sandsea"):buyId(WATER_OF_LIFE, 1)
    if not ok then
        error(LABEL .. ": could not buy Water of Life in sandsea: "
            .. tostring(err), 0)
    end
    local spent = 0
    while bot.inventory.count(WATER_OF_LIFE) < 1 and spent < 10000 do
        spent = spent + bot.wait(250)
    end
    if bot.inventory.count(WATER_OF_LIFE) < 1 then
        error(LABEL .. ": Water of Life did not arrive after buying it", 0)
    end
end

-- One Restoring Nature (4660) turn-in. The potion is a reward choice,
-- so it is not waited on as a guaranteed reward; count it explicitly.
local function runRestoringNature()
    local q = accept(4660)
    if not q then
        error(LABEL .. ": quest 4660 did not accept for Restoring Nature", 0)
    end
    buyWaterOfLife()
    huntCellStep("brightoak", "r2", "Left", "Bright Treeant", "Bright Ore", 3)
    huntCellStep("brightoak", "r2", "Left", "Wolfwood", "Herbal Remedy", 4)
    local before = bot.inventory.count(POTION)
    local ok, err = Shared.turnIn(q, { register_rewards = true, wait_rewards = false })
    if not ok then
        error(LABEL .. ": quest 4660 turn-in failed: " .. tostring(err), 0)
    end
    if not Shared.waitFor(POTION, before + 1, { timeout = 20000 }) then
        error(LABEL .. ": Restoration of Nature Potion did not arrive "
            .. "after quest 4660", 0)
    end
    q.waitChain()
end

-- The rune quests consume 1, 2, 3 and then 4 potions, so top the bag
-- up with 4660 turn-ins until it holds the count the next rune needs.
local function naturePotion(quant)
    if bot.inventory.count(POTION) >= quant then return end
    -- Skua joins Whitemap first: without the room reset the potion
    -- reward stops dropping after the first turn-ins of a session.
    local arrived, joinErr = bot.travel("whitemap")
    if arrived == false then
        error(LABEL .. ": could not join whitemap: " .. tostring(joinErr), 0)
    end
    while bot.inventory.count(POTION) < quant do
        runRestoringNature()
    end
end

-- Daily 803, the Sparrow's Blood source quest 4806 needs. The daily
-- itself lives in bots/dailies/sparrows-blood; this story cannot
-- continue without the blood, so a capped daily is still an error here.
local function sparrowsBlood()
    local ok, err, capped = SparrowsBlood.ensure()
    if not ok then
        error(LABEL .. ": Sparrow's Blood is needed for quest 4806 but "
            .. tostring(err)
            .. (capped and "; rerun after the daily reset" or ""), 0)
    end
end

local function aelfred()
    if completedBefore(4644) then return end

    equipTempOwl()

    mapItemQuest(4637, "rivensylth", { 3944 })

    killQuest(4638, "rivensylth", {
        { monster = "Cave Creeper", item = "Cave Creeper Earlobe", qty = 9 },
    })

    mapItemQuest(4639, "rivensylth", { 3945 })

    killQuest(4640, "rivensylth", {
        { monster = "Mushroom", item = "Defensive Mechanics Utilized", qty = 8 },
    })

    if not completedBefore(4641) then
        local q = accept(4641)
        if q then
            -- Hunt first: collectForQuest waits for full turn-in
            -- readiness, which includes the Straw hunted afterwards.
            huntStep("pines", "Pine Grizzly", "Straw", 3)
            local ok, err = collectForQuest(q, "rivensylth", { 3948 })
            if not ok then
                error(LABEL .. ": quest 4641 " .. tostring(err), 0)
            end
            turnIn(q)
        end
    end

    killQuest(4642, "rivensylth", {
        { monster = "Cave Creeper", item = "Forest Enemy Defeated", qty = 10 },
    })

    mapItemQuest(4643, "rivensylth", { 3946 })

    killQuest(4644, "rivensylth", {
        { monster = "Avada", item = "Avada Defeated", qty = 1 },
    })
end

-- Omnomnoms (820) is a daily that pays Paddylump's Elixir; draw a banked
-- one into the bag first. A cached completed status on a daily survives
-- the reset in a long-running session, so let the server's accept answer
-- decide whether today's reward is still available.
local function ensureElixir()
    Shared.ensureBag(ELIXIR, 1)
    if bot.inventory.count(ELIXIR) >= 1 then return end
    local q = bot.quest(820)
    local known, knownErr = q.ensureKnown()
    if not known then
        error(LABEL .. ": daily quest 820 did not load: "
            .. tostring(knownErr), 0)
    end
    if (q.isDailyComplete and q.isDailyComplete()) or q.isCompleted() then
        error(LABEL .. ": Paddylump's Elixir is needed for quest 4662 but "
            .. "daily quest 820 is already done today; rerun after the "
            .. "daily reset", 0)
    end
    local accepted, err = q.accept()
    if not accepted then
        error(LABEL .. ": Paddylump's Elixir is needed for quest 4662 and "
            .. "daily quest 820 did not accept: " .. tostring(err), 0)
    end
    local ok, doneErr = Shared.completeQuest(820, "cloister", {
        { monster = "Acornent", item = "Wiggly Worm", qty = 15 },
        { monster = "Karasu", item = "MegaMite", qty = 10 },
    }, { register_rewards = true, temp = true })
    if not ok then
        if tostring(doneErr):lower():find("missing badge", 1, true) then
            error(LABEL .. ": Paddylump's Elixir is needed for quest 4662 "
                .. "but daily quest 820 is already done today; rerun after "
                .. "the daily reset", 0)
        end
        error(LABEL .. ": daily quest 820 failed: " .. tostring(doneErr), 0)
    end
    if not Shared.waitFor(ELIXIR, 1, { timeout = 10000 }) then
        error(LABEL .. ": Paddylump's Elixir did not arrive after daily quest 820", 0)
    end
end

local function avenGreywhorl(repFarm)
    if completedBefore(4668) then return end

    bot.drop.add({ POTION, ELIXIR })

    if not completedBefore(4466) and (bot.questValue(199) or 0) < 9 then
        killQuest(4466, "brightoak", {
            { monster = "Bright Treeant", item = "Thorned Rose", qty = 10 },
        })
    end

    mapItemQuest(4659, "elfhame", { 3983 }, {
        { monster = "Ruin Stalker", item = "Ruin Stalker Defeated", qty = 6 },
    })

    if not completedBefore(4660) then
        runRestoringNature()
    end

    if not completedBefore(4661) then
        naturePotion(1)
        killQuest(4661, "elfhame", {
            { monster = "Blighted Deer", item = "Blighted Deer Cleared", qty = 5 },
        })
    end

    if not completedBefore(4662) then
        ensureElixir()
        local q = accept(4662)
        if q then
            huntStep("elfhame", "Ruin Dweller", "Ruin Dweller Defeated", 12)
            turnIn(q)
        end
    end

    if not completedBefore(4663) then
        naturePotion(2)
        killQuest(4663, "elfhame", {
            { monster = "Wolfrider", item = "Wolfrider Maimed", qty = 4 },
        })
    end

    killQuest(4664, "elfhame", {
        { monster = "Ratawampus", item = "Ratawampus Defeated", qty = 12 },
    })

    if not completedBefore(4665) then
        naturePotion(3)
        completeQuest(4665, "elfhame", {
            { monster = "Ratawampus", item = "Ratawampus Cleared", qty = 2 },
            { monster = "Ruin Dweller", item = "Ruin Dweller Cleared", qty = 3 },
        })
    end

    if not completedBefore(4666) then
        naturePotion(4)
        completeQuest(4666, "elfhame", {
            { monster = "Ruin Stalker", item = "Ruin Stalker Contained", qty = 6,
                cell = "r2", pad = "Left" },
        })
    end

    if repFarm then return end

    mapItemQuest(4667, "elfhame", { 3984 })

    killQuest(4668, "elfhame", {
        { monster = "Guardian Spirit", item = "Guardian Defeated", qty = 1 },
    })
end

local function flixSpiderwhisp()
    if completedBefore(4470) or (bot.questValue(199) or 0) >= 19 then return end

    killQuest(4469, "brightoak", {
        { monster = "Hootbear", item = "Corralled Hootbear", qty = 8 },
    })

    mapItemQuest(4470, "brightoak", { 3667 }, {
        { monster = "Brightpool Guardian", item = "Brightpool Subdued", qty = 9 },
    })
end

local function lapisPart1()
    if completedBefore(4468) or (bot.questValue(199) or 0) >= 19 then return end

    mapItemQuest(4467, "brightoak", { 3666 }, {
        { monster = "Grove Spore", item = "Herbal Spore", qty = 10 },
    })

    killQuest(4468, "brightoak", {
        { monster = "Twisted Goblin", item = "Goblin Guts", qty = 8 },
    })
end

local function ravinosPart1()
    if completedBefore(4700) then return end

    if not completedBefore(4463) and (bot.questValue(199) or 0) < 19 then
        completeQuest(4463, "brightoak", {
            { monster = "Wolfwood", item = "Corrupted Fang", qty = 2,
                cell = "r2", pad = "Left" },
            { monster = "Hootbear", item = "Shriveled Claw", qty = 4,
                cell = "r3", pad = "Left" },
            { monster = "Tainted Earth", item = "Muddy Vial", qty = 2,
                cell = "r6", pad = "Left" },
        })
    end

    mapItemQuest(4692, "darkheart", { 4052 })

    killQuest(4693, "darkheart", {
        { monster = "Mutated Leech", item = "Mutated Leech Slain", qty = 9 },
    })

    killQuest(4694, "darkheart", {
        { monster = "Mutated Leech", item = "Supplies Gathered", qty = 9 },
    })

    mapItemQuest(4695, "darkheart", { 4053 }, {
        { monster = "Wisterrora", item = "Wisterrora Defeated", qty = 5 },
    })

    mapItemQuest(4696, "darkheart", { 4054 }, {
        { monster = "Toxic Grove Spider", item = "Toxic Grove Spider Defeated", qty = 7 },
    })

    if not completedBefore(4697) then
        local q = accept(4697)
        if q then
            huntStep("brightoak", "Brightpool Guardian", "Brightpool Core Retrieved", 7)
            local ok, err = collectForQuest(q, "darkheart", { 4055 })
            if not ok then
                error(LABEL .. ": quest 4697 " .. tostring(err), 0)
            end
            turnIn(q)
        end
    end

    completeQuest(4698, "darkheart", {
        { monster = "Tainted Earth", item = "Tainted Earth Removed", qty = 8,
            cell = "Enter", pad = "Spawn" },
        { monster = "Toxic Grove Spider", item = "Toxic Grove Spider Dispatched", qty = 5,
            cell = "r2", pad = "Left" },
        { monster = "Mutated Leech", item = "Mutated Leech Slain", qty = 6,
            cell = "Enter", pad = "Spawn" },
    })

    mapItemQuest(4699, "darkheart", { 4056 })

    killQuest(4700, "darkheart", {
        { monster = "Gaiazor", item = "Gaiazor Defeated", qty = 1 },
    })
end

-- The token quests: each turn-in consumes the previous token and
-- grants the next, so they run in order on the tokens already in the bag.
-- The unslotted steps persist only through their tokens, so after a relog
-- the bag decides which step is next instead of a lost quest status.
local RAVINOS_TOKENS = {
    "Ravinos Token I", "Ravinos Token II", "Ravinos Token III",
    "Ravinos Token IV", "Ravinos Token V",
}

local function haveToken(name)
    if bot.inventory.count(name) > 0 then return true end
    if bot.inventory.count(name, "bank") > 0 then
        Shared.withdrawBank(name)
        return bot.inventory.count(name) > 0
    end
    return false
end

local function haveAnyToken(tokens, from)
    for i = from or 1, #tokens do
        if haveToken(tokens[i]) then return true end
    end
    return false
end

local function ravinosPart2()
    if completedBefore(4804) then return end

    bot.drop.add(RAVINOS_TOKENS)

    if not haveAnyToken(RAVINOS_TOKENS, 1) then
        mapItemQuest(4799, "gaiazor", { 4204 })
    end

    if not haveAnyToken(RAVINOS_TOKENS, 2) then
        completeQuest(4800, "gaiazor", {
            { monster = "Wolfwood", item = "Wolfwood Slain", qty = 4 },
            { monster = "Wisterrora", item = "Wisterrora Slain", qty = 4 },
            { monster = "Tree Golem", item = "Tree Golem Slain", qty = 4 },
        })
    end

    if not haveAnyToken(RAVINOS_TOKENS, 3) then
        completeQuest(4801, "gaiazor", {
            { monster = "Tree Golem", item = "Lapis' Runestones", qty = 1 },
            { monster = "Wolfwood", item = "Flix's Fertilizer", qty = 1 },
            { monster = "Wisterrora", item = "Zephyr's Toolkit", qty = 1 },
        })
    end

    if not haveAnyToken(RAVINOS_TOKENS, 4) then
        mapItemQuest(4802, "gaiazor", { 4205 }, {
            { monster = "Tree Golem", item = "Tree Golem Roots", qty = 5 },
            { monster = "Wisterrora", item = "Wisterrora Thorns", qty = 5 },
        })
    end

    if not haveAnyToken(RAVINOS_TOKENS, 5) then
        local q = accept(4803)
        if q then
            huntStep("darkheart", "Toxic Grove Spider", "Grove Spider Silk", 6)
            huntStep("bloodtusk", "Trollola Plant", "Trollola Nectar", 5)
            huntStep("firestorm", "Sulfur Imp", "Searbush", 2)
            turnIn(q)
        end
    end

    mapItemQuest(4804, "gaiazor", { 4206 })
end

local function lapisPart2()
    if completedBefore(4808) then return end

    local tokens = { "Lapis Token I", "Lapis Token II", "Lapis Token III" }
    bot.drop.add(tokens)

    if not haveAnyToken(tokens, 1) then
        completeQuest(4805, "gaiazor", {
            { monster = "Wolfwood", item = "Wolfwood Twigs", qty = 7 },
            { monster = "Wisterrora", item = "Drop of Wisterrora Ichor", qty = 1 },
        })
    end

    if not haveAnyToken(tokens, 2) then
        sparrowsBlood()
        local q = accept(4806)
        if q then turnIn(q) end
    end

    if not haveToken("Lapis Token III") then
        local q = accept(4807)
        if q then
            local ok, err = collectForQuest(q, "gaiazor", { 4207, 4208, 4209 })
            if not ok then
                error(LABEL .. ": quest 4807 " .. tostring(err), 0)
            end
            turnIn(q)
        end
    end

    -- Skua accepts 4808 before the token chain; Minerva refuses an
    -- accept below the slot gate, and 4805 is what reaches it, so the
    -- accept happens here with Lapis Token III already in the bag.
    mapItemQuest(4808, "gaiazor", { 4210 })
end

local function ravinosPart3()
    if completedBefore(4810) then return end

    lapisPart2()

    killQuest(4809, "gaiazor", {
        { monster = "Nevanna", item = "Nevanna Defeated", qty = 1 },
    })

    killQuest(4810, "gaiazor", {
        { monster = "Gaiazor", item = "Gaiazor Defeated", qty = 1 },
    })
end

local function dailyQuest(id, map, steps)
    local quest = bot.quest(id)
    if (quest.isDailyComplete and quest.isDailyComplete())
        or (quest.isCompleted and quest.isCompleted()) then
        print(LABEL .. ": daily quest " .. id
            .. " is already done today, skipping")
        return
    end
    local q = Shared.acceptQuest(id, { skip_once = true })
    if not q then
        print(LABEL .. ": daily quest " .. id .. " is not available now, skipping")
        return
    end
    for _, need in ipairs(steps) do
        local ok, err = Shared.huntItem(map, need, { temp = true })
        if not ok then
            error(LABEL .. ": quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        if tostring(turnErr):lower():find("missing badge", 1, true) then
            print(LABEL .. ": daily quest " .. id
                .. " is already done today, skipping")
            return
        end
        error(LABEL .. ": quest " .. id .. " turn-in failed: "
            .. tostring(turnErr), 0)
    end
end

local function extraRep()
    dailyQuest(4471, "brightoak", {
        { monster = "Bright Treeant", item = "Treeant Trunk", qty = 5 },
        { monster = "Wolfwood", item = "Wolfwood Fur", qty = 7,
            cell = "r8", pad = "Spawn" },
    })

    dailyQuest(4472, "brightoak", {
        { monster = "Brightpool Guardian", item = "Disciplined Guardian", qty = 7 },
    })
end

local function run(opts)
    opts = opts or {}
    if completedBefore(4810) then
        print(LABEL .. ": Brightoak already complete")
        return
    end

    aelfred()
    avenGreywhorl(opts.repFarm)
    if opts.repFarm then
        print(LABEL .. ": unlocked through 4666, quest 4667 left for the rep farm")
        return
    end

    flixSpiderwhisp()
    lapisPart1()
    ravinosPart1()
    ravinosPart2()
    lapisPart2()
    ravinosPart3()
    extraRep()

    print(LABEL .. ": Brightoak complete")
end

function M.brightoak(opts)
    run(opts)
    return true
end

-- Runs Ælfred and Aven Greywhorl through 4666, which opens the
-- repeatable rep quest 4667 without completing it.
function M.unlock()
    return M.brightoak({ repFarm = true })
end

function M.main(opts)
    opts = opts or {}
    if opts.repFarm == nil and MINERVA.inputs["Stop at"] == "Rep unlock" then
        opts.repFarm = true
    end
    return M.brightoak(opts)
end

if IS_MAIN then
    M.main()
end

return M
