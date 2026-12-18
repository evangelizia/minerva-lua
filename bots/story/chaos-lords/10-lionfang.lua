--- name: Lionfang
--- keywords: story, chaos, lionfang, darkblood, 13 lords of chaos

-- Lionfang, the tenth Lord of Chaos, ported from Core13LoC.Lionfang.
-- Quests 2612-2814 run through Blackhorn, Onslaught Tower, Falguard,
-- Death Pits, Venom Vaults and Storm Temple.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

-- Onslaught Tower's toxic rooms need the Undead Fighter temp armor worn
-- until the amulets are placed (quest 2627); map item 68 in the tower
-- grants it once quest 2621 is done.
local TOXIC_ARMOR = 2096
local TOXIC_ARMOR_MAP_ITEM = 68

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Lionfang: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then return end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Lionfang: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("Lionfang: " .. tostring(err), 0) end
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
            error("Lionfang: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("Lionfang: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function wearToxicArmor()
    if completedBefore(2627) then return end
    if bot.inventory.count(TOXIC_ARMOR, { scope = "equipped" }) >= 1 then return end
    local arrived, joinErr = bot.travel("onslaughttower")
    if arrived == false then
        error("Lionfang: could not join onslaughttower: " .. tostring(joinErr), 0)
    end
    if bot.player.map == nil
        or tostring(bot.player.map):lower() ~= "onslaughttower" then
        error("Lionfang: could not join onslaughttower", 0)
    end
    if bot.inventory.count(TOXIC_ARMOR, { scope = "equipped" }) >= 1 then return end
    local started = engine.now()
    while bot.inventory.count(TOXIC_ARMOR, { temp = true }) < 1 do
        if engine.now() - started >= 30000 then
            error("Lionfang: Undead Fighter temp armor did not arrive"
                .. " in onslaughttower", 0)
        end
        engine.send("getMapItem", TOXIC_ARMOR_MAP_ITEM)
        bot.wait(500)
    end
    started = engine.now()
    while bot.inventory.count(TOXIC_ARMOR, { scope = "equipped" }) < 1 do
        if engine.now() - started >= 10000 then
            error("Lionfang: could not equip Undead Fighter temp armor", 0)
        end
        pcall(bot.inventory.equip, TOXIC_ARMOR)
        bot.wait(500)
    end
end

local function run()
    if completedBefore(2814) then
        print("Lionfang: already complete")
        return
    end

    killQuest(2612, "blackhorn", {
        { monster = "Restless Undead", item = "Undead Searched", qty = 5 },
    })
    mapItemQuest(2613, "blackhorn", { 1615 })
    killQuest(2614, "blackhorn", {
        { monster = "Tomb Spider", item = "Spider Silk", qty = 6 },
    })
    mapItemQuest(2615, "blackhorn", { 1616 }, {
        { monster = "Restless Undead", item = "Scrap Of Cloth", qty = 3 },
        { monster = "Tomb Spider", item = "Gas Bladder", qty = 3 },
    })
    mapItemQuest(2616, "blackhorn", { 1617 })
    killQuest(2617, "blackhorn", {
        { monster = "Bonefeeder Spider", item = "Bonefeeder Defeated", qty = 1 },
    })
    mapItemQuest(2618, "blackhorn", { 1618 })
    killQuest(2619, "blackhorn", {
        { monster = "Tomb Spider", item = "Spider Venom", qty = 4 },
    })
    killQuest(2620, "blackhorn", {
        { monster = "Restless Undead", item = "Undead Fungus", qty = 6 },
    })
    mapItemQuest(2621, "blackhorn", { 1619 })

    wearToxicArmor()
    mapItemQuest(2622, "onslaughttower", { 1620, 1621, 1622, 1623 })
    wearToxicArmor()
    killQuest(2623, "onslaughttower", {
        { monster = "Golden Caster", item = "Soldiers Searched", qty = 8 },
    })
    wearToxicArmor()
    killQuest(2624, "onslaughttower", {
        { monster = "Golden Caster", item = "Amulet of Protection", qty = 4 },
    })
    wearToxicArmor()
    mapItemQuest(2625, "onslaughttower", { 1624 })
    wearToxicArmor()
    mapItemQuest(2626, "onslaughttower", { 1625 })
    wearToxicArmor()
    mapItemQuest(2627, "onslaughttower", { 1626 })
    killQuest(2628, "onslaughttower", {
        { monster = "Golden Caster", item = "Knight Searched", qty = 6 },
    })
    mapItemQuest(2629, "onslaughttower", { 1627 })
    killQuest(2630, "onslaughttower", {
        { monster = "Maximillian Lionfang", item = "Lionfang Defeated", qty = 1 },
    })

    killQuest(2666, "falguard", {
        { monster = "Chaonslaught Caster", item = "Soldiers Defeated", qty = 8 },
    })
    mapItemQuest(2667, "falguard", { 1628 })
    killQuest(2668, "falguard", {
        { monster = "Chaonslaught Warrior", item = "Chaonslaught Shield", qty = 2 },
        { monster = "Chaonslaught Cavalry", item = "Chaonslaught Sword", qty = 3 },
    })
    mapItemQuest(2669, "falguard", { 1629 })
    killQuest(2670, "falguard", {
        { monster = "Chaonslaught Warrior", item = "Chaorupted Armor Scrap", qty = 5 },
    })
    mapItemQuest(2671, "falguard", { 1630 })
    mapItemQuest(2672, "falguard", { 1631 })
    killQuest(2673, "falguard", {
        { monster = "Chaonslaught Caster", item = "Spellswords Silenced", qty = 10 },
    })
    mapItemQuest(2674, "falguard", { 1632 })
    killQuest(2675, "falguard", {
        { monster = "Primarch", item = "Enemy Defeated", qty = 1 },
    })

    killQuest(2720, "deathpits", {
        { monster = "Rotting Darkblood", item = "Rotting Defeated", qty = 3 },
    })
    mapItemQuest(2721, "deathpits", { 1691 })
    killQuest(2722, "deathpits", {
        { monster = "Rotting Darkblood", item = "Rotten Rib Bones", qty = 10 },
    })
    killQuest(2723, "deathpits", {
        { monster = "Rotting Darkblood", item = "Intact Skull", qty = 1 },
    })
    killQuest(2724, "deathpits", {
        { monster = "Ghastly Darkblood", item = "Ghastly Defeated", qty = 4 },
    })
    killQuest(2725, "deathpits", {
        { monster = "Ghastly Darkblood", item = "Old Map Found", qty = 1 },
    })
    mapItemQuest(2726, "deathpits", { 1692 })
    killQuest(2727, "deathpits", {
        { monster = "Rotting Darkblood", item = "Rotting Defeated", qty = 3 },
    })
    killQuest(2728, "deathpits", {
        { monster = "Ghastly Darkblood", item = "Ghastly Defeated", qty = 3 },
    })
    killQuest(2729, "deathpits", {
        { monster = "Sundered Darkblood", item = "Sundered Defeated", qty = 5 },
    })
    mapItemQuest(2730, "deathpits", { 1693 })
    killQuest(2731, "deathpits", {
        { monster = "Sundered Darkblood", item = "Primarch Mace", qty = 1 },
        { monster = "Rotting Darkblood", item = "Primarch Trident", qty = 1 },
        { monster = "Ghastly Darkblood", item = "Primarch Spear", qty = 1 },
    })
    mapItemQuest(2732, "deathpits", { 1694 })
    mapItemQuest(2740, "deathpits", { 1695 }, {
        { monster = "Wrathful Vestis", item = "Vestis Defeated", qty = 1 },
    })

    mapItemQuest(2792, "venomvaults", { 1724 })
    killQuest(2793, "venomvaults", {
        { monster = "Chaonslaught Warrior", item = "Warriors defeated", qty = 6 },
    })
    mapItemQuest(2794, "venomvaults", { 1725 })
    mapItemQuest(2796, "venomvaults", { 1726 })
    if not completedBefore(2798) then
        killQuest(2797, "venomvaults", {
            { monster = "Chaonslaught Caster", item = "Mages Defeated", qty = 6 },
        })
        mapItemQuest(2798, "venomvaults", { 1727 })
    end
    killQuest(2799, "venomvaults", {
        { monster = "Chaonslaught Caster", item = "Spell Pouch", qty = 3 },
    })
    killQuest(2800, "venomvaults", {
        { monster = "Chaonslaught Warrior", item = "Potion Vial", qty = 1 },
    })
    killQuest(2801, "venomvaults", {
        { monster = "Chaonslaught Caster", item = "Heating Element", qty = 1 },
    })
    mapItemQuest(2802, "venomvaults", { 1728 })
    killQuest(2803, "venomvaults", {
        { monster = "Chaonslaught Caster", item = "Courtyard Key", qty = 1 },
    })
    killQuest(2804, "venomvaults", {
        { monster = "Manticore", item = "Manticore Defeated", qty = 1 },
    })

    mapItemQuest(2805, "stormtemple", { 1729 })
    killQuest(2806, "stormtemple", {
        { cell = "r1", pad = "Left", item = "Lightning Boots", qty = 1 },
    })
    killQuest(2807, "stormtemple", {
        { monster = "Chaonslaught Caster", item = "Guards Defeated", qty = 6 },
    })
    killQuest(2808, "stormtemple", {
        { monster = "Chaonslaught Caster", item = "Lightning Key", qty = 1 },
    })
    mapItemQuest(2809, "stormtemple", { 1730 })
    killQuest(2810, "stormtemple", {
        { monster = "Chaonslaught Caster", item = "Storm Bottle", qty = 4 },
    })
    mapItemQuest(2811, "stormtemple", { 1731 })
    killQuest(2812, "stormtemple", {
        { monster = "Chaonslaught Cavalry", item = "Chaos Lance", qty = 5 },
    })
    mapItemQuest(2813, "stormtemple", { 1732 })
    killQuest(2814, "stormtemple", {
        { monster = "Chaos Lord Lionfang", item = "Lionfang Defeated", qty = 1 },
    })
    print("Lionfang: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
