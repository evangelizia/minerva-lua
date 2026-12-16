--- name: Kitsune
--- keywords: story, chaos, kitsune, yokai, 13 lords of chaos

-- Kitsune, the third Lord of Chaos, ported from Core13LoC.Kitsune.
-- Quests 380-488 run in order. Cell-pinned hunts stay in the cells Skua names,
-- since the Nopperabo pieces and junkyard spirits drop per cell. The final
-- fight publishes the boss rules that pause attacks while Kitsune is
-- Shapeshifted.

local IS_MAIN = bot.isMain()

local M = {}

local COLLECT_TIMEOUT = 30000
local COLLECT_PACE = 1000
local REWARD_TIMEOUT = 20000
local REWARD_POLL = 250
local HUNT_TIMEOUT = 600000
local BOSS_TIMEOUT = 600000

local function lower(text)
    return tostring(text or ""):lower()
end

local function bagQty(item)
    if type(item) == "number" then
        local row = engine.inventory.items[item]
        return row and (row.qty or 0) or 0
    end
    local wanted = lower(item)
    local total = 0
    for _, row in pairs(engine.inventory.items or {}) do
        if lower(row.name) == wanted then total = total + (row.qty or 1) end
    end
    return total
end

-- A chain quest is done once its slot has reached the quest's own value.
local function completedBefore(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return false end
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return false end
    return bot.questValue(data.slot) >= (data.value or 0)
end

local function waitFor(item, qty, timeout)
    local spent = 0
    local limit = timeout or REWARD_TIMEOUT
    while bagQty(item) < qty do
        if spent >= limit then return false end
        spent = spent + bot.wait(REWARD_POLL)
    end
    return true
end

local function joinMap(map)
    bot.travel(map)
    if not engine.player.map or lower(engine.player.map) ~= lower(map) then
        error("Kitsune: could not join " .. map, 0)
    end
end

local function accept(id)
    local q = bot.quest(id)
    local ok, err = q.accept()
    if not ok then
        local data = q.data()
        if data and data.once and lower(err):find("one time quest only", 1, true) then
            return nil
        end
        error("Kitsune: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function waitRewards(q)
    local data = q.data()
    local rewards = data and data.reward_items and data.reward_items.itemsS
    for _, reward in ipairs(rewards or {}) do
        local id = reward.item_id
        if id and id > 0 and not reward.coins and not waitFor(id, reward.qty or 1) then
            error("Kitsune: quest " .. q.id .. " reward "
                .. tostring(reward.name or id) .. " did not arrive", 0)
        end
    end
end

local function turnIn(q, wait_rewards)
    local ok, err = q.turnIn()
    if not ok then
        error("Kitsune: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    if wait_rewards ~= false then waitRewards(q) end
end

-- Kills in one named cell, staying there; no monster means anything alive in
-- the cell. An armed checkpoint lets the wait tick revive and walk back.
local function huntInCell(map, cell, pad, monster, item, qty)
    if bagQty(item) >= qty then return true end
    bot.travel(map, cell, pad)
    if not engine.player.map or lower(engine.player.map) ~= lower(map) then
        return false, "could not join " .. map
    end
    local here = bot.cell()
    if here and lower(here) ~= lower(cell) then
        return false, "could not reach " .. cell
    end
    bot.checkpoint()
    bot.drop.add(item)
    local query
    if type(monster) == "number" then
        local id = monster
        query = function(found) return found == id end
    elseif monster then
        local wanted = lower(monster)
        query = function(_, row) return lower(row.name) == wanted end
    else
        query = function() return true end
    end
    local started = engine.now()
    while bagQty(item) < qty do
        local remaining = HUNT_TIMEOUT - (engine.now() - started)
        if remaining <= 0 then
            bot.checkpoint(nil)
            return false, "hunt timed out: " .. tostring(item)
        end
        if bot.monster(query) then
            local result = bot.kill(query, { timeout = remaining })
            bot.drop.pickup({ item })
            if result ~= "killed" then bot.wait(250) end
        else
            bot.wait(250)
        end
    end
    bot.checkpoint(nil)
    return true
end

local function monsterCell(monster)
    local wanted = lower(monster)
    local rows = {}
    for id, row in pairs(engine.placements()) do
        if row.cell and row.name and lower(row.name) == wanted then
            rows[#rows + 1] = { id = id, cell = row.cell }
        end
    end
    table.sort(rows, function(a, b) return a.id < b.id end)
    return rows[1] and rows[1].cell
end

-- Quest-objective temp items can be granted on a kill without appearing in
-- the monster's drop table, so bot.hunt cannot see them. Kill the placed
-- monster directly and watch the bag instead.
local function huntMonster(map, monster, item, qty)
    if not engine.player.map or lower(engine.player.map) ~= lower(map) then
        joinMap(map)
    end
    local cell = monsterCell(monster)
    if not cell then
        return false, "no placement for " .. tostring(monster)
    end
    return huntInCell(map, cell, nil, monster, item, qty)
end

local function huntItem(map, need)
    if need.cell then
        return huntInCell(map, need.cell, need.pad or "Left", need.monster, need.item, need.qty)
    end
    local ok, err = bot.hunt(need.item, need.qty, { map = map, monster = need.monster })
    if ok then return true end
    if need.monster then
        engine.log("Kitsune: hunting " .. need.monster .. " without its drop table")
        local killed, kill_err = huntMonster(map, need.monster, need.item, need.qty)
        if killed then return true end
        return false, kill_err or err
    end
    return false, err
end

local function collectMapItems(id, map, items)
    joinMap(map)
    local spent = 0
    while true do
        local missing = false
        for _, need in ipairs(items) do
            if bagQty(need.item) < need.qty then
                missing = true
                if spent >= COLLECT_TIMEOUT then
                    error("Kitsune: quest " .. id .. " map item " .. need.send
                        .. " did not arrive", 0)
                end
                engine.send("getMapItem", need.send)
                spent = spent + bot.wait(COLLECT_PACE)
            end
        end
        if not missing then break end
    end
end

local function completeQuest(id, map, steps)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, step in ipairs(steps) do
        if step.collect then
            collectMapItems(id, map, step.collect)
        elseif step.kill then
            local ok, err = huntItem(map, step.kill)
            if not ok then
                error("Kitsune: quest " .. id .. " hunt "
                    .. tostring(step.kill.item) .. " failed: " .. tostring(err), 0)
            end
        end
    end
    turnIn(q)
end

local function killQuest(id, map, kills)
    local steps = {}
    for _, kill in ipairs(kills) do steps[#steps + 1] = { kill = kill } end
    completeQuest(id, map, steps)
end

local function mapQuest(id, map, collect)
    completeQuest(id, map, { { collect = collect } })
end

-- Quest 488: Escherion-style shared rules handle the Shapeshifted aura. The
-- kill repeats until the temporary quest item lands.
local function defeatKitsune()
    if completedBefore(488) then return end
    local q = accept(488)
    if not q then return end
    bot.combat.rules("Kitsune", "rules.kitsune")
    if not bot.travel("kitsune", "Boss", "Left") then
        error("Kitsune: could not reach kitsune Boss", 0)
    end
    bot.checkpoint()
    bot.drop.add("Defeated Kitsune")
    local started = engine.now()
    while bagQty("Defeated Kitsune") < 1 do
        local remaining = BOSS_TIMEOUT - (engine.now() - started)
        if remaining <= 0 then
            bot.checkpoint(nil)
            error("Kitsune: Defeated Kitsune did not arrive", 0)
        end
        engine.waitUntil(function() return bot.monster("Kitsune") ~= nil end, 15000)
        local result = bot.kill("Kitsune", { timeout = remaining })
        if result ~= "killed" then
            bot.checkpoint(nil)
            error("Kitsune: Kitsune fight ended: " .. tostring(result), 0)
        end
        bot.drop.pickup({ "Defeated Kitsune" })
        waitFor("Defeated Kitsune", 1, 5000)
    end
    bot.checkpoint(nil)
    turnIn(q)
end

local function run()
    if completedBefore(488) then
        print("Kitsune: already complete")
        return
    end

    completeQuest(380, "yokaiboat", {
        { collect = { { send = 64, item = "Board the Ship", qty = 1 } } },
        { kill = { monster = "Kappa Ninja", item = "Kappa Ninja Slain", qty = 7 } },
    })
    completeQuest(381, "yokaiboat", {
        { kill = { cell = "r4", pad = "Spawn", item = "Sail Permit", qty = 1 } },
    })
    killQuest(382, "dragonkoi", {
        { monster = "Ryoku", item = "Finalist Medal", qty = 1 },
    })
    killQuest(402, "hachiko", {
        { monster = "Samurai Nopperabo", item = "Samurai Questioned", qty = 5 },
        { monster = "Ninja Nopperabo", item = "Ninja Questioned", qty = 5 },
    })
    completeQuest(403, "hachiko", {
        { kill = { monster = "Samurai Nopperabo", item = "Note from DT", qty = 1,
            cell = "Ox", pad = "Center" } },
    })
    completeQuest(405, "hachiko", {
        { kill = { monster = "Samurai Nopperabo", item = "Rat-Ox-Tiger Piece", qty = 1,
            cell = "Tiger", pad = "Center" } },
        { kill = { monster = "Ninja Nopperabo", item = "Rabbit-Dragon-Snake piece", qty = 1,
            cell = "Snake", pad = "Center" } },
        { kill = { monster = "Samurai Nopperabo", item = "Horse-Sheep-Monkey piece", qty = 1,
            cell = "Horse", pad = "Center" } },
        { kill = { monster = "Ninja Nopperabo", item = "Rooster-Dog-Pig Piece", qty = 1,
            cell = "Pig", pad = "Center" } },
    })
    killQuest(406, "hachiko", {
        { monster = "Dai Tengu", item = "Soldiers Rescued", qty = 1 },
    })
    mapQuest(466, "bamboo", {
        { send = 90, item = "Jinmenju Clue", qty = 1 },
    })
    killQuest(467, "bamboo", {
        { monster = "Tanuki", item = "Jinmenju Fruit Core", qty = 5 },
        { monster = "Tanuki", item = "Charred Paper Talisman", qty = 1 },
    })
    killQuest(468, "bamboo", {
        { monster = "SoulTaker", item = "Jinmenju Fruit Bundle", qty = 1 },
    })
    mapQuest(469, "junkyard", {
        { send = 91, item = "Tsukumo-Gami Tribute", qty = 1 },
    })
    -- The Wild item names are the quest items; the junkyard spirits share one
    -- monster type, so Skua targets their placements by MonMapID.
    killQuest(470, "junkyard", {
        { monster = 1, item = "Wild Kara-Kasa", qty = 5,
            cell = "Enter", pad = "Left" },
        { monster = 4, item = "Wild Bura-Bura", qty = 4,
            cell = "r2", pad = "Left" },
        { monster = 3, item = "Wild Biwa-Bokuboku", qty = 3,
            cell = "r2", pad = "Left" },
        { monster = 6, item = "Wild Koto-Furunushi", qty = 2,
            cell = "r3", pad = "Left" },
        { monster = 2, item = "Wild Bakezouri", qty = 1,
            cell = "Enter", pad = "Left" },
    })
    killQuest(471, "junkyard", {
        { monster = "Onibaba", item = "Fresh Liver", qty = 1 },
    })
    killQuest(473, "yokairiver", {
        { monster = "Funa-yurei", item = "Nori Recipe", qty = 1 },
        { monster = "Funa-yurei", item = "Cucumber Recipe", qty = 1 },
        { monster = "Funa-yurei", item = "Sumeshi Recipe", qty = 1 },
    })
    completeQuest(474, "yokairiver", {
        { kill = { monster = "Kappa Ninja", item = "Dried Nori Leaf", qty = 6,
            cell = "r4", pad = "Left" } },
        { kill = { monster = "Kappa Ninja", item = "Sumeshi Bundle", qty = 3,
            cell = "r4", pad = "Left" } },
        { kill = { monster = "Kappa Ninja", item = "Fresh Cucumber", qty = 1,
            cell = "r4", pad = "Left" } },
        { collect = { { send = 92, item = "Kappa Maki Roll", qty = 1 } } },
    })
    killQuest(476, "yokairiver", {
        { monster = "Nure Onna", item = "Nure Snake Skin", qty = 1 },
    })
    killQuest(477, "yokaigrave", {
        { monster = "Skello Kitty", item = "Skello Kitty Tail", qty = 10 },
    })
    killQuest(478, "yokaigrave", {
        { monster = "Ninja Nopperabo", item = "Ninja Face Mask", qty = 4 },
        { monster = "Samurai Nopperabo", item = "Samurai Face Mask", qty = 4 },
    })
    killQuest(479, "yokaigrave", {
        { monster = "Neko Mata", item = "Neko Mata Defeated", qty = 1 },
    })
    killQuest(481, "odokuro", {
        { monster = "O-dokuro", item = "Defeated O-Dokuro", qty = 1 },
    })
    killQuest(484, "yokaiwar", {
        { monster = "O-Dokuro's Head", item = "O-dokuro's Head Defeated", qty = 1 },
    })
    defeatKitsune()
    print("Kitsune: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
