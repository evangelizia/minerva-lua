--- name: The Theft of Light
--- keywords: story, queen of monsters, theft of light, celestialrealm, lostruins, infernalspire, malxas

-- The Theft of Light, ported from CoreQOM.aTheftofLight.
-- Quests 4495-4509 and 5374-5387 run through the Celestial Realm,
-- the Lost Ruins and the Infernal Spire, ending at Malxas.
-- Fights with the equipped class; Skua's Solo class swaps are not ported.
-- Holy Oil needs Fishing rank 2 to buy from the fishing shop.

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

local function buyInBag(shopId, map, item, qty)
    if bot.inventory.count(item) >= qty then return end
    local ok, err = bot.shop(shopId, map):buy(item, qty)
    if not ok then
        error("Queen of Monsters: could not buy " .. tostring(item) .. ": "
            .. tostring(err), 0)
    end
    local spent = 0
    while bot.inventory.count(item) < qty and spent < 10000 do
        spent = spent + bot.wait(250)
    end
    if bot.inventory.count(item) < qty then
        error("Queen of Monsters: " .. tostring(item) .. " did not arrive after buying it", 0)
    end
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
        error("Queen of Monsters: no placement for monster " .. mapId, 0)
    end
    local ok, err = Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false })
    if not ok then
        error("Queen of Monsters: hunt " .. tostring(item) .. " failed: "
            .. tostring(err), 0)
    end
end

-- 4503 pays the Annointed Cage Key (31052) that 4506 turns in. Skua re-runs
-- this when the key is missing, so the guard is the key count, not 4503.
local function cageKeyQuest()
    if bot.inventory.count(31052) >= 1 then return end
    local fishing = bot.faction("Fishing")
    if fishing and (fishing.rank or 0) < 2 then
        print("Queen of Monsters: Holy Oil needs Fishing rank 2 (currently "
            .. tostring(fishing.rank or 0) .. ")")
    end
    local q = accept(4503)
    if not q then return end
    buyInBag(356, "fishing", "Holy Oil", 1)
    huntMapId("lostruins", 8, "Cage Key", 1)
    turnIn(q)
end

local function run()
    if completedBefore(5387) then
        print("Queen of Monsters: The Theft of Light already complete")
        return
    end

    bot.drop.add(31052)

    mapItemQuest(4495, "celestialrealm", { 3698 }, {
        { monster = "Celestial Bird of Paradise", item = "Golden Grain", qty = 1 },
        { monster = "Fallen Knight", item = "Bright Flower Seed", qty = 10 },
    })

    if not completedBefore(4496) then
        local q = accept(4496)
        if q then
            buyInBag(1100, "embersea", "Basic Guard Potion", 10)
            local ok, err = Shared.huntWithCheckpoint(
                { item = "Potion", qty = 10, map = "celestialrealm" })
            if not ok then
                error("Queen of Monsters: quest 4496 hunt Potion failed: "
                    .. tostring(err), 0)
            end
            ok, err = Shared.huntWithCheckpoint(
                { item = "Spell Notes", qty = 5, map = "celestialrealm" })
            if not ok then
                error("Queen of Monsters: quest 4496 hunt Spell Notes failed: "
                    .. tostring(err), 0)
            end
            turnIn(q)
        end
    end

    mapItemQuest(4497, "celestialrealm", { 3696 })

    if not completedBefore(4498) then
        local q = accept(4498)
        if q then
            local ok, err = Shared.collectMapItems("crashsite", {
                { send = 106, item = "Dwakel Decoder", qty = 1 },
            })
            if not ok then
                error("Queen of Monsters: quest 4498 " .. tostring(err), 0)
            end
            ok, err = Shared.huntMonster("celestialrealm", "Infernal Knight",
                "Map of Lore", 1)
            if not ok then
                error("Queen of Monsters: quest 4498 hunt Map of Lore failed: "
                    .. tostring(err), 0)
            end
            turnIn(q)
        end
    end

    mapItemQuest(4499, "celestialrealm", { 3693 })

    mapItemQuest(4500, "lostruins", { 3694 }, {
        { monster = "Underworld Hound", item = "Underworld Hound Defeated", qty = 5 },
    })

    killQuest(4501, "lostruins", {
        { monster = "Fallen Knight", item = "Fallen Knight Slain", qty = 10 },
    })

    completeQuest(4502, "lostruins", {
        { monster = "Underworld Hound", item = "Clue 1", qty = 1 },
        { monster = "Infernal Imp", item = "Clue 2", qty = 1 },
        { monster = "Fallen Knight", item = "Clue 3", qty = 1 },
        { monster = "Infernal Knight", item = "Clue 4", qty = 1,
            cell = "r5", pad = "Left" },
    })

    cageKeyQuest()

    if not completedBefore(4504) then
        local q = accept(4504)
        if q then
            buyInBag(1100, "embersea", "Potent Guard Potion", 10)
            local ok, err = Shared.huntMonster("lostruins", "Fallen Knight",
                "Infernal Enemy Defeated", 15)
            if not ok then
                error("Queen of Monsters: quest 4504 hunt failed: " .. tostring(err), 0)
            end
            turnIn(q)
        end
    end

    mapItemQuest(4505, "lostruins", { 3697 }, {
        { monster = "Fallen Knight", item = "Brimstone-Stained Gauntlet", qty = 5 },
        { monster = "Underworld Hound", item = "Onyx Spike", qty = 3 },
    })

    cageKeyQuest()

    mapItemQuest(4506, "lostruins", { 3695 })

    killQuest(4507, "lostruins", {
        { monster = "Infernal Warlord", item = "Infernal Warlord Defeated", qty = 1 },
    })

    killQuest(4509, "lostruinswar", {
        { monster = "Infernal Imp", item = "Infernal Warrior Defeated", qty = 5 },
    })

    killQuest(4508, "lostruinswar", {
        { monster = "Diabolical Warlord", item = "Diabolical Warlord Defeated!", qty = 1 },
    })

    completeQuest(5374, "infernalspire", {
        { monster = "Fallen Knight", item = "Fallen Knight Slain", qty = 8 },
        { monster = "Underworld Hound", item = "Underworld Hound Slain", qty = 8 },
    })

    mapItemQuest(5375, "infernalspire", { 4729, 4730 }, {
        { monster = "Fallen Knight", item = "Celestial Silk", qty = 1,
            cell = "r2", pad = "Left" },
        { monster = "Underworld Hound", item = "Torn Feathers", qty = 1 },
    })

    killQuest(5376, "infernalspire", {
        { monster = "Helzekiel", item = "Helzekiel Defeated", qty = 1 },
    })

    completeQuest(5377, "infernalspire", {
        { monster = "Dungeon Fiend", item = "Infernal Key", qty = 6,
            cell = "r7", pad = "Left" },
        { monster = "Dungeon Fiend", item = "Dungeon Fiend Slain", qty = 6,
            cell = "r7", pad = "Left" },
        { monster = "Infernal Hound", item = "Infernal Hound Slain", qty = 6,
            cell = "r7", pad = "Left" },
    })

    mapItemQuest(5378, "infernalspire", { 4731 })

    mapItemQuest(5379, "infernalspire", { 4732 }, {
        { monster = "Dungeon Fiend", item = "Celestial Energy", qty = 6 },
    })

    killQuest(5380, "infernalspire", {
        { monster = "Garvodeus", item = "Garvodeus Defeated", qty = 1 },
    })

    completeQuest(5381, "infernalspire", {
        { monster = "Fallen Knight", item = "Override Code", qty = 1,
            cell = "r13", pad = "Left" },
        { monster = "Fallen Knight", item = "Fallen Knight Slain", qty = 6,
            cell = "r13", pad = "Left" },
        { monster = "Infernal Imp", item = "Infernal Imp Slain", qty = 6 },
    })

    mapItemQuest(5382, "infernalspire", { 4733 })
    mapItemQuest(5383, "infernalspire", { 4734 })

    killQuest(5384, "infernalspire", {
        { monster = "Azkorath", item = "Azkorath Defeated", qty = 1 },
    })

    completeQuest(5385, "infernalspire", {
        { monster = "Infernal Knight", item = "Infernal Knight Slain", qty = 8 },
        { monster = "Grievous Fiend", item = "Grievous Fiend Slain", qty = 8 },
    })

    mapItemQuest(5386, "infernalspire", { 4735 })

    killQuest(5387, "infernalspire", {
        { monster = "Malxas", item = "Malxas Defeated", qty = 1 },
    })

    print("Queen of Monsters: The Theft of Light complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
