--- name: Sepulchure's Rise
--- keywords: story, sepulchure saga, sepulchures rise, valley of doom, ebonslate, alteon fight, darkplane

-- Sepulchure's Rise, ported from CoreSepulchure.SepulchuresRise.
-- Quests 6356-6408 (chain slots 272-273) through the Valley
-- of Doom, Guardian Tower, Ebonslate, the Alteon fight and
-- the Darkplane. Quests 6396-6398 are parallel
-- farming quests Skua does not run. Fights with the equipped
-- class; Skua's Farm/Solo class swaps are not ported, so bring
-- a solo-capable class for the boss hunts (Yargol Magebane,
-- Ebonslate Bruiser, Dethrix, Victorious).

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
        error("SepulchuresRise: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("SepulchuresRise: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("SepulchuresRise: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("SepulchuresRise: " .. tostring(err), 0) end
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
            error("SepulchuresRise: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("SepulchuresRise: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function huntMapId(map, mapId, item, qty)
    bot.travel(map)
    local cell
    for id, row in pairs(engine.placements()) do
        if tonumber(id) == mapId then
            cell = row.cell
            break
        end
    end
    if not cell then
        error("SepulchuresRise: no placement for monster " .. mapId, 0)
    end
    local ok, err = Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false })
    if not ok then
        error("SepulchuresRise: hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

local function buyInBag(shopId, map, item, qty)
    if bot.inventory.count(item) >= qty then return end
    local ok, err = bot.shop(shopId, map):buy(item, qty)
    if not ok then
        error("SepulchuresRise: could not buy " .. tostring(item) .. ": "
            .. tostring(err), 0)
    end
    local spent = 0
    while bot.inventory.count(item) < qty and spent < 10000 do
        spent = spent + bot.wait(250)
    end
    if bot.inventory.count(item) < qty then
        error("SepulchuresRise: " .. tostring(item) .. " did not arrive after buying it", 0)
    end
end

local function run()
    if completedBefore(6408) then
        print("SepulchuresRise: already complete")
        return
    end

    if not completedBefore(6356) then
        local q = accept(6356)
        if q then
            buyInBag(1599, "valleyofdoom", "Valen Gear", 1)
            turnIn(q)
        end
    end
    killQuest(6357, "valleyofdoom", {
        { monster = "Shadow Imp", item = "Shadow Monsters Slain", qty = 10 },
    })
    killQuest(6358, "valleyofdoom", {
        { monster = "Shadow Imp", item = "Infernal Energy", qty = 8 },
    })
    mapItemQuest(6359, "valleyofdoom", { 5873 })
    killQuest(6360, "valleyofdoom", {
        { monster = "Shadow Beast", item = "Shadow Beasts Slain", qty = 8 },
        { monster = "Shadow Person", item = "Shadow People Slain", qty = 8 },
    })
    killQuest(6361, "valleyofdoom", {
        { monster = "Doom Guardian", item = "Blackened Key", qty = 1 },
    })
    mapItemQuest(6362, "valleyofdoom", { 5872 })
    killQuest(6363, "valleyofdoom", {
        { cell = "r7", pad = "Left", monster = "Doom Star", item = "Doomstar Destroyed", qty = 1 },
        { cell = "r7", pad = "Left", monster = "Doom Scythe", item = "Doomscythe Destroyed", qty = 1 },
        { cell = "r7", pad = "Left", monster = "Doom Axe", item = "Doomaxe Destroyed", qty = 1 },
        { cell = "r8", pad = "Left", monster = "Doom Blade", item = "Doom Blade Destroyed", qty = 1 },
        { cell = "r8", pad = "Left", monster = "Doom Knight Armor", item = "Doom Knight Armor Destroyed", qty = 1 },
    })

    if not completedBefore(6364) then
        local q = accept(6364)
        if q then
            huntMapId("valleyofdoom", 25, "Doomknight Armor Defeated", 1)
            turnIn(q)
        end
    end

    mapItemQuest(6365, "guardiantower", { 5871 })
    killQuest(6366, "guardiantower", {
        { monster = "Slime", item = "Vial of Slime", qty = 8 },
    })
    killQuest(6367, "guardiantower", {
        { monster = "Yargol Magebane", item = "Wand of Mithrax", qty = 1 },
    })
    -- 6368 The Wedding autocompletes in Skua; nothing to do.
    killQuest(6369, "valleyofdoom", {
        { monster = "Shadow Imp", item = "Shadow Oil", qty = 5 },
    })
    mapItemQuest(6370, "ebonslate", { 5895 })
    killQuest(6371, "ebonslate", {
        { monster = "Mind Con-Troll", item = "Mind Con-Troll Defeated", qty = 6 },
    })
    killQuest(6372, "ebonslate", {
        { monster = "Sp-Eye", item = "Sp-Eye Eye Smashed", qty = 5 },
    })
    mapItemQuest(6373, "ebonslate", { 5896 }, {
        { monster = "Ebonslate Guard", item = "Ebonslate Guards Defeated", qty = 2 },
    })
    -- The Ebonslate Key also drops off the Lycan Brutes (wiki:
    -- Sir Valen's Quests); Skua's KillQuest batches every
    -- requirement off the monster, so both items are hunted.
    mapItemQuest(6374, "ebonslate", { 5897 }, {
        { monster = "Lycan Brute", item = "Lycan Brutes Defeated", qty = 2 },
        { monster = "Lycan Brute", item = "Ebonslate Key", qty = 1 },
    })
    mapItemQuest(6375, "ebonslate", { 5898 })
    killQuest(6376, "ebonslate", {
        { monster = "Ebonslate Knight", item = "Clue", qty = 3 },
    })
    killQuest(6377, "ebonslate", {
        { monster = "Mind Con-Troll", item = "Troll Gem", qty = 6 },
    })
    mapItemQuest(6378, "ebonslate", { 5899 })
    killQuest(6379, "ebonslate", {
        { monster = "Ebonslate Knight", item = "Ebonslate Blade", qty = 8 },
    })
    killQuest(6380, "ebonslate", {
        { monster = "Ebonslate Bruiser", item = "Ebonslate Bruiser Defeated", qty = 1 },
    })

    -- Skua fights Dethrix directly here (Bot.Kill.Monster, then a
    -- 10s wait) under an inverted QuestProgression check; this
    -- runs the intended form: accept, kill, turn in when ready.
    if not completedBefore(6381) then
        local q = accept(6381)
        if q then
            bot.travel("ebonslate", "r11", "Left")
            bot.kill("Dethrix", { timeout = 120000 })
            bot.wait(10000)
            if q.isReady() then turnIn(q) end
        end
    end

    killQuest(6382, "guardiantowerb", {
        { monster = "Slime", item = "Shadow of the Living", qty = 6 },
    })
    killQuest(6383, "guardiantowerb", {
        { monster = "Slime", item = "Core of Slime", qty = 8 },
    })
    killQuest(6384, "guardiantowerb", {
        { monster = "Yargol Magebane", item = "Heart of Yargol", qty = 1 },
    })
    killQuest(6385, "guardiantowerb", {
        { monster = "Slime", item = "Potent Shadow", qty = 6 },
    })
    killQuest(6386, "guardiantowerb", {
        { monster = "Guardian Selby", item = "Guardians Slain", qty = 3 },
        { monster = "Guardian Garen", item = "Guardian Garen's Key", qty = 1 },
    })
    killQuest(6387, "guardiantowerb", {
        { monster = "Guardian Garen", item = "Guardians Slain", qty = 3 },
        { monster = "Guardian Selby", item = "Guardian Selby's Key", qty = 1 },
    })
    mapItemQuest(6388, "guardiantowerb", { 5901 }, {
        { monster = "Guardian Bolton", item = "Guardian Bolton Slain", qty = 1 },
    })
    killQuest(6389, "ebondungeon", {
        { monster = "Ebonslate Imp", item = "Imp Slain", qty = 8 },
    })
    mapItemQuest(6390, "ebondungeon", { 5902 })
    killQuest(6391, "ebondungeon", {
        { monster = "Ebon Dungeon Guard", item = "Dungeon Guard Slain", qty = 8 },
    })
    killQuest(6392, "ebondungeon", {
        { monster = "Elite Dungeon Guard", item = "Dungeon Key", qty = 1 },
    })
    mapItemQuest(6393, "ebondungeon", { 5903, 5904 })
    killQuest(6394, "ebondungeon", {
        { monster = "Dethrix", item = "Dethrix Slain", qty = 1 },
    })
    killQuest(6395, "ebondungeon", {
        { monster = "Ebon Dungeon Guard", item = "Life Force", qty = 10 },
    })
    killQuest(6399, "alteonfight", {
        { monster = "King Alteon", item = "Defeat Alteon", qty = 1 },
    })
    mapItemQuest(6400, "alteonfight", { 5910 })
    killQuest(6401, "darkplane", {
        { monster = "Shadow Beast", item = "Doomblade Empowered", qty = 8 },
    })
    killQuest(6402, "darkplane", {
        { monster = "Guardian Knight", item = "Guardian Knight Defeated", qty = 10 },
    })
    killQuest(6403, "darkplane", {
        { monster = "Light Spirit", item = "Light Spirit Slain", qty = 8 },
    })
    killQuest(6404, "darkplane", {
        { monster = "Shadow Beast", item = "Doomblade Empowered", qty = 8 },
    })
    mapItemQuest(6405, "darkplane", { 5911 })
    killQuest(6406, "darkplane", {
        { monster = "Guardian Knight", item = "Battalion Member Slain", qty = 6 },
    })
    killQuest(6407, "darkplane", {
        { monster = "Victorious", item = "Victorious Slain", qty = 1 },
    })
    killQuest(6408, "darkplane", {
        { monster = "Shadow Beast", item = "Crystallized Memory", qty = 10 },
    })
    print("SepulchuresRise: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
