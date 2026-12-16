--- name: Vath
--- keywords: story, chaos, vath, dwarfhold, 13 lords of chaos

-- Vath, the second Lord of Chaos, ported from Core13LoC.Vath. Quests 319-363
-- run in order, including the 327 -> 323 gold hand-in, the Upper City Key
-- loop, and the Thermite door before his prison.

local IS_MAIN = bot.isMain()

local M = {}

local COLLECT_TIMEOUT = 30000
local COLLECT_PACE = 1000
local REWARD_TIMEOUT = 20000
local REWARD_POLL = 250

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

local function questData(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return nil end
    return q.data()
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
        error("Vath: could not join " .. map, 0)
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
        error("Vath: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function waitRewards(q)
    local data = q.data()
    local rewards = data and data.reward_items and data.reward_items.itemsS
    for _, reward in ipairs(rewards or {}) do
        local id = reward.item_id
        if id and id > 0 and not reward.coins and not waitFor(id, reward.qty or 1) then
            error("Vath: quest " .. q.id .. " reward "
                .. tostring(reward.name or id) .. " did not arrive", 0)
        end
    end
end

local function turnIn(q, wait_rewards)
    local ok, err = q.turnIn()
    if not ok then
        error("Vath: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    if wait_rewards ~= false then waitRewards(q) end
end

local function hunt(id, map, items)
    local q = accept(id)
    if not q then return nil end
    for _, need in ipairs(items) do
        local ok, err = bot.hunt(need.item, need.qty, { map = map, monster = need.monster })
        if not ok then
            error("Vath: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    return q
end

local function killQuest(id, map, items, force)
    if not force and completedBefore(id) then return end
    local q = hunt(id, map, items)
    if q then turnIn(q) end
end

local function mapQuest(id, map, send, item, qty)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    joinMap(map)
    local spent = 0
    while bagQty(item) < qty do
        if spent >= COLLECT_TIMEOUT then
            error("Vath: quest " .. id .. " map item " .. send .. " did not arrive", 0)
        end
        engine.send("getMapItem", send)
        spent = spent + bot.wait(COLLECT_PACE)
    end
    turnIn(q)
end

local function chainQuest(id, force)
    if not force and completedBefore(id) then return end
    local q = accept(id)
    if q then turnIn(q) end
end

-- Follow your Nose! gives the gold for Give Snowbeard His Gold.
local function followYourNose()
    if completedBefore(323) then return end
    if bagQty("Snowbeard's Gold") < 1 then
        killQuest(327, "pines", {
            { monster = "Pine Troll", item = "Pine Air Freshener", qty = 1 },
        }, true)
    end
    if not waitFor("Snowbeard's Gold", 1) then
        error("Vath: Snowbeard's Gold did not arrive", 0)
    end
    chainQuest(323, true)
end

-- Talc to Me hands over the Upper City Key; retry it if the key is missing.
local function upperCityKey()
    if completedBefore(343) then return end
    local tries = 0
    while bagQty("Upper City Key") < 1 do
        tries = tries + 1
        if tries > 5 then
            error("Vath: Upper City Key did not arrive", 0)
        end
        local q = hunt(340, "dwarfhold", {
            { monster = "Albino Bat", item = "Block of Talc", qty = 1 },
        })
        turnIn(q, false)
        waitFor("Upper City Key", 1, 5000)
    end
    chainQuest(343, true)
end

-- Like Butter takes the Thermite at Vath's door before turning in downstairs.
local function likeButter()
    if completedBefore(354) then return end
    if not bot.travel("vath", "CutCap", "Left") then
        error("Vath: could not reach vath CutCap", 0)
    end
    bot.wait(2500)
    local data = questData(354)
    if not data or not data.slot or not data.value then
        error("Vath: quest 354 has no chain slot", 0)
    end
    engine.send("updateQuest", data.slot, data.value)
    local spent = 0
    while bot.questValue(data.slot) < data.value do
        if spent >= 3000 then break end
        spent = spent + bot.wait(100)
    end
    if bagQty("Thermite") < 1 then
        local q = hunt(353, "dwarfprison", {
            { monster = "Balboa", item = "Balboa Core", qty = 4 },
            { monster = "Albino Bat", item = "Rusted Claw", qty = 3 },
            { monster = "Chaos Drow", item = "Magnesium Flare", qty = 1 },
        })
        turnIn(q)
    end
    if not waitFor("Thermite", 1) then
        error("Vath: Thermite did not arrive", 0)
    end
    if not bot.travel("dwarfprison", "Enter", "Right") then
        error("Vath: could not enter dwarfprison", 0)
    end
    local q = accept(354)
    if q then turnIn(q) end
end

-- Big Bada-Boom needs the Tee-En-Tee from Explosives 101.
local function bigBadaBoom()
    if completedBefore(357) then return end
    if bagQty("Tee-En-Tee") < 1 then
        local q = hunt(356, "dwarfprison", {
            { monster = "Albino Bat", item = "Nitrate Elements", qty = 3 },
            { monster = "Chaos Drow", item = "Drow Shoelaces", qty = 3 },
            { monster = "Balboa", item = "Flint Stone", qty = 2 },
        })
        turnIn(q)
    end
    if not waitFor("Tee-En-Tee", 1) then
        error("Vath: Tee-En-Tee did not arrive", 0)
    end
    joinMap("dwarfprison")
    chainQuest(357, true)
end

local function run()
    if completedBefore(363) then
        print("Vath: already complete")
        return
    end

    mapQuest(319, "tavern", 56, "Sister's Blessing", 7)
    killQuest(320, "pines", {
        { monster = "Pine Grizzly", item = "Bear Skin", qty = 5 },
    })
    killQuest(321, "pines", {
        { monster = "Red Shell Turtle", item = "Red Turtle Shell", qty = 5 },
    })
    killQuest(322, "pines", {
        { monster = "Twistedtooth", item = "Chaorrupted Skin", qty = 1 },
    })
    killQuest(324, "pines", {
        { monster = "Red Shell Turtle", item = "Red Shell Spittoon", qty = 6 },
    })
    killQuest(325, "pines", {
        { monster = "Pine Grizzly", item = "Bear Teeth", qty = 6 },
    })
    killQuest(326, "pines", {
        { monster = "LeatherWing", item = "Leatherwing Feathers", qty = 8 },
    })
    followYourNose()

    mapQuest(344, "dwarfhold", 60, "Memory Stone", 1)
    killQuest(331, "mountainpath", {
        { monster = "Ore Balboa", item = "Water Stones", qty = 3 },
    })
    killQuest(332, "mountainpath", {
        { monster = "Vultragon", item = "Vultragon Beak", qty = 6 },
    })
    killQuest(333, "dwarfhold", {
        { monster = "Chaos Drow", item = "Food Pouch", qty = 8 },
    })
    killQuest(334, "dwarfhold", {
        { monster = "Glow Worm", item = "Vials of Glow Ichor", qty = 3 },
    })
    killQuest(335, "dwarfhold", {
        { monster = "Albino Bat", item = "Piles of Bat Guano", qty = 8 },
    })
    killQuest(336, "dwarfhold", {
        { monster = "Chaotic Draconian", item = "Draconian Weapon", qty = 8 },
    })
    mapQuest(337, "dwarfhold", 59, "Limestones", 7)
    killQuest(338, "dwarfhold", {
        { monster = "Chaos Drow", item = "Gold Deposits", qty = 5 },
    })
    killQuest(339, "dwarfhold", {
        { monster = "Chaotic Draconian", item = "Chaos Gemeralds", qty = 6 },
    })
    upperCityKey()
    killQuest(341, "dwarfhold", {
        { monster = "Amadeus", item = "Key Mold", qty = 1 },
    })

    mapQuest(346, "uppercity", 61, "Vath's Plans", 1)
    killQuest(347, "uppercity", {
        { monster = "Drow Assassin", item = "Assassin Hoods", qty = 6 },
    })
    killQuest(348, "uppercity", {
        { monster = "Chaotic Draconian", item = "Draconian Claws", qty = 3 },
    })
    killQuest(349, "uppercity", {
        { monster = "Chaos Egg", item = "Cracked Egg", qty = 12 },
    })
    killQuest(350, "uppercity", {
        { monster = "Terradactyl", item = "Terradactyl Wings", qty = 1 },
    })
    killQuest(351, "uppercity", {
        { monster = "Rhino Beetle", item = "Beetle Glands", qty = 3 },
    })
    killQuest(352, "uppercity", {
        { monster = "Cave Lizard", item = "Lizard Gizzard", qty = 1 },
    })
    killQuest(353, "dwarfprison", {
        { monster = "Balboa", item = "Balboa Core", qty = 4 },
        { monster = "Chaos Drow", item = "Magnesium Flare", qty = 1 },
        { monster = "Albino Bat", item = "Rusted Claw", qty = 3 },
    })
    likeButter()
    killQuest(355, "dwarfprison", {
        { monster = "Warden Elfis", item = "Elfis' Keyring", qty = 1 },
    })
    bigBadaBoom()

    mapQuest(362, "roc", 62, "Rock Roc Defeated", 1)
    mapQuest(363, "stalagbite", 63, "Defeated Vath", 1)
    print("Vath: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
