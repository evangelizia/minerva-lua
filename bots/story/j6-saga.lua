--- name: J6 Saga
--- keywords: story, j6, j6 saga, j6saga, saga, chronospan, hyperspace, alley

-- J6 Saga, ported from Story/J6Saga.cs. Completes the storyline through quest
-- 2858, including the early access chain, ChronoSpan rank 2 and the shop
-- purchases. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local ChronoSpan = require("bots.rep.chronospan")

local LABEL = "J6 Saga"
local CHAIN_TIMEOUT = 5000
local COLLECT_TIMEOUT = 30000
local COLLECT_PACE = 1000
local MAP_TIMEOUT = 20000
local TEMP_ARMOR = 8733
local TEMP_ARMOR_ITEM = 499
local HYPERIUM_COORDS_ITEM = 4883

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
    local ok, err = Shared.turnIn(q, { wait_rewards = false })
    if not ok then
        error(LABEL .. ": quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    if q.data() and q.data().once then q.waitChain(CHAIN_TIMEOUT) end
end

local function sameText(a, b)
    return a ~= nil and b ~= nil
        and tostring(a):lower() == tostring(b):lower()
end

-- A public destination joins as "<map>-<instance>" (hyperium-1) while the
-- send named the plain map; a private destination is the exact area sent.
-- Accept the instance suffix only for the plain-map destination.
local function hostAreaMatches(hostArea, destArea, map)
    if sameText(hostArea, destArea) then return true end
    if not sameText(destArea, map) then return false end
    local plain = tostring(hostArea):match("^(.-)-%d+$") or tostring(hostArea)
    return sameText(plain, map)
end

local function waitMapArea(map, area)
    local spent = 0
    while spent < MAP_TIMEOUT do
        if sameText(engine.player.map, map) then
            if not bot.isHost() then return true end
            local okArea, hostArea = pcall(engine.call, "get", "world.strAreaName")
            local okEntered, entered = pcall(engine.call, "get", "world.mapEntered")
            if okArea and okEntered and hostAreaMatches(hostArea, area, map)
                and entered == true then
                return true
            end
        end
        spent = spent + bot.wait(100)
    end
    return false
end

local function setClientQuestValue(slot, value)
    return bot.setQuestValue(slot, value)
end

local function withClientQuestValues(values, fn)
    if not bot.isHost() then
        fn()
        return
    end
    local saved = {}
    for _, pair in ipairs(values) do
        if saved[pair[1]] == nil then
            saved[pair[1]] = bot.questValue(pair[1])
        end
    end
    local ok, err = pcall(function()
        for _, pair in ipairs(values) do
            local set, setErr = setClientQuestValue(pair[1], pair[2])
            if not set then error(setErr, 0) end
        end
        fn()
    end)
    local restoreErr
    for slot, value in pairs(saved) do
        local restored, why = setClientQuestValue(slot, value)
        if not restored then restoreErr = why end
    end
    if not ok then error(err, 0) end
    if restoreErr then
        error(LABEL .. ": client quest value restore failed: "
            .. tostring(restoreErr), 0)
    end
end

local function acceptedOnClient(id)
    local ok, status = pcall(engine.call, "get",
        "world.questTree." .. tostring(id) .. ".status")
    return ok and status ~= nil
end

-- A stopped join can leave the MoonyardB bypass value on the client, which
-- makes the script think the whole saga is finished. Restore the value of an
-- accepted quest and let the run resume from it.
local function repairClientProgress()
    if not bot.isHost() then return end
    for _, entry in ipairs({
        { id = 1173, slot = 28, value = 8 },
        { id = 2831, slot = 28, value = 17 },
    }) do
        if acceptedOnClient(entry.id) and bot.questValue(entry.slot) >= entry.value then
            local set, setErr = setClientQuestValue(entry.slot, entry.value - 1)
            if not set then
                error(LABEL .. ": could not repair client quest slot "
                    .. tostring(entry.slot) .. ": " .. tostring(setErr), 0)
            end
            engine.log(LABEL .. ": repaired client quest value for " .. entry.id)
        end
    end
end

local function joinMapArea(map, cell, pad)
    local ok, joined = pcall(bot.joinArea, map, cell, pad)
    if not ok then return false, tostring(joined) end
    if joined == false then return false, "could not join " .. tostring(map) end
    return true
end

-- The coordinates the hyperium send uses are learned from the
-- J6 quiz node in the saloon (Skua's hyperium join collects it
-- before sending): quest 674's turn-in needs no items, so
-- turning it in alone never teaches them and the server
-- refuses the send. Click the node first, every time: accounts
-- that already turned 674 in without it are stuck in exactly
-- that state, and the click is harmless once known. The click
-- grants the coordinates item on the floor and can be refused
-- as too soon, so click until it actually appears.
local function coordsLearned()
    if bot.inventory.count(HYPERIUM_COORDS_ITEM) > 0 then return true end
    for _, drop in ipairs(engine.drops()) do
        if drop.item_id == HYPERIUM_COORDS_ITEM then return true end
    end
    return false
end

local function learnHyperiumCoords()
    local arrived = bot.travel("saloon", "R7", "Left")
    if arrived == false then return false end
    bot.quest(674).accept()
    for _ = 1, 5 do
        engine.send("getMapItem", 109)
        bot.wait(1500)
        if coordsLearned() then return true end
    end
    return false
end

local function joinHyperium()
    if bot.inArea("hyperium") then return true end
    if not learnHyperiumCoords() then
        return false, "could not learn hyperium coords in saloon"
    end
    -- The coords send only accepts the plain map name: a named private
    -- instance (hyperium-<number>) is refused silently, and a gotoTown
    -- into hyperium is refused from anywhere. Send the slug and let the
    -- server assign the instance; waits below accept any hyperium one.
    for attempt = 1, 2 do
        if bot.inArea("hyperium") then return true end
        bot.prepareTransfer()
        engine.send("serverUseItem", "+", 5041, "525,275", "hyperium")
        if waitMapArea("hyperium", "hyperium") then return true end
        if attempt == 1 then
            engine.log(LABEL .. ": hyperium did not open, trying again")
        end
    end
    return false, "could not join hyperium"
end

local function hyperiumLift()
    local ok, err = joinHyperium()
    if not ok then return false, err end
    -- Stay in the instance the send landed in: travelling would try to
    -- re-join hyperium under this run's private name, which the server
    -- refuses. Entering R10 is a move within the landed instance.
    local arrived
    if sameText(engine.player.map, "hyperium") then
        arrived = bot.move("R10", "Left")
    else
        arrived = bot.travel("hyperium", "R10", "Left")
    end
    if not arrived then
        return false, "could not reach hyperium R10"
    end
    return true
end

local function ensureZephyrus()
    if bot.inArea("zephyrus") then return true end
    local ok, err = hyperiumLift()
    if not ok then return false, err end
    return joinMapArea("zephyrus", "R2", "Up")
end

local function ensureMoonyard()
    if bot.inArea("moonyard") then return true end
    local ok, err = hyperiumLift()
    if not ok then return false, err end
    -- Moonyard has no Enter cell to walk or transfer into: the hyperium
    -- R10 transfer lands in MoonCut and the server refuses Enter as a
    -- special-quest-action frame. Join the map alone and stay there.
    local joined, result = pcall(bot.travel, "moonyard")
    if not joined then return false, tostring(result) end
    if result == false then return false, "could not join moonyard" end
    return true
end

local function ensureMoonyardB()
    if bot.inArea("moonyardb") then return true end
    local ok, err = ensureMoonyard()
    if not ok then return false, err end

    if bot.inventory.count(TEMP_ARMOR, "temp") == 0 then
        local started = engine.now()
        while bot.inventory.count(TEMP_ARMOR, "temp") == 0 do
            engine.send("getMapItem", TEMP_ARMOR_ITEM)
            bot.wait(COLLECT_PACE)
            if engine.now() - started >= MAP_TIMEOUT then
                return false, "temp armor " .. TEMP_ARMOR .. " did not arrive"
            end
        end
    end

    if bot.inventory.count(TEMP_ARMOR, "equipped") == 0 then
        local equipped, equipErr = bot.inventory.equip(TEMP_ARMOR)
        if not equipped then
            return false, "could not equip temp armor " .. TEMP_ARMOR .. ": "
                .. tostring(equipErr)
        end
        local spent = 0
        while bot.inventory.count(TEMP_ARMOR, "equipped") == 0
            and spent < CHAIN_TIMEOUT do
            spent = spent + bot.wait(100)
        end
        if bot.inventory.count(TEMP_ARMOR, "equipped") == 0 then
            return false, "temp armor " .. TEMP_ARMOR .. " did not equip"
        end
    end

    if not bot.travel("moonyard", "MoonCut", "Left") then
        return false, "could not reach moonyard MoonCut"
    end

    local joined, joinErr = pcall(withClientQuestValues, { { 28, 35 } }, function()
        local arrived, arrivalErr = joinMapArea("moonyardb")
        if not arrived then error(arrivalErr, 0) end
    end)
    if not joined then return false, tostring(joinErr) end
    return true
end

local function ensureBypassMap(map, values)
    if bot.inArea(map) then return true end
    local ok, err = pcall(withClientQuestValues, values, function()
        local joined, joinErr = joinMapArea(map)
        if not joined then error(joinErr, 0) end
    end)
    if not ok then return false, tostring(err) end
    return true
end

-- Hyperspace chapter nodes sit in the Enter lobby. A fresh private
-- instance entered mid-chapter can spawn the player in the chapter
-- screen instead, where the node never answers. Force Enter.
local function ensureHyperspace()
    if bot.inArea("hyperspace") and sameText(bot.cell(), "Enter") then
        return true
    end
    local joined, result = pcall(bot.travel, "hyperspace", "Enter", "Spawn")
    if not joined then return false, tostring(result) end
    if result == false then return false, "could not join hyperspace Enter" end
    return true
end

local function prepareMap(map)
    if map == "zephyrus" then return ensureZephyrus() end
    if map == "moonyard" then return ensureMoonyard() end
    if map == "moonyardb" then return ensureMoonyardB() end
    if map == "marsh2" then return ensureBypassMap("marsh2", { { 58, 8 } }) end
    if map == "djinn" then return ensureBypassMap("djinn", { { 36, 28 } }) end
    if map == "hyperspace" then return ensureHyperspace() end
    return true
end

local function visitMap(map)
    local ok, err = prepareMap(map)
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
end

local function collectMapItem(q, map, sends)
    local ready, prepErr = prepareMap(map)
    if not ready then return false, tostring(prepErr) end
    local arrived, joinErr = bot.travel(map)
    if arrived == false then
        return false, "could not join " .. tostring(map) .. ": " .. tostring(joinErr)
    end
    local here = engine.player.map
    if here == nil or tostring(here):lower() ~= tostring(map):lower() then
        return false, "could not join " .. tostring(map)
    end
    -- Accumulate wait time instead of reading the wall clock: waits
    -- paused by a cutscene must not burn the collect timeout.
    local spent = 0
    while not q.isReady() do
        for _, send in ipairs(sends) do
            if spent >= COLLECT_TIMEOUT then
                return false, "map item " .. tostring(send) .. " did not arrive in "
                    .. tostring(map)
            end
            engine.send("getMapItem", send)
            spent = spent + bot.wait(COLLECT_PACE)
            if q.isReady() then return true end
        end
    end
    return true
end

-- Skua marks quest 811 complete on the client before the oil hunts; only
-- move the chain forward when the quest has a real slot.
local function setChainValue(id)
    if not bot.isHost() then return end
    local q = bot.quest(id)
    if not q.ensureKnown() then return end
    local data = q.data()
    if not data or not data.slot or data.slot < 0 or not data.value then return end
    if bot.questValue(data.slot) >= data.value then return end
    local set, setErr = setClientQuestValue(data.slot, data.value)
    if not set then
        error(LABEL .. ": quest " .. id .. " chain value did not update: "
            .. tostring(setErr), 0)
    end
end

-- The mop and pillow are non-temporary equipment, so the quest turn-in needs
-- a copy in the bag and not the bank, house or an equip slot.
local function buyQuestItem(shopId, map, item)
    if bot.inventory.count(item, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(item)
        if not ok then return false, err end
        local spent = 0
        while bot.inventory.count(item, "equipped") > 0 and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        if bot.inventory.count(item, "equipped") > 0 then
            return false, tostring(item) .. " is still equipped"
        end
    end
    if bot.inventory.count(item) == 0 then
        bot.inventory.ensureBank()
        if bot.inventory.count(item, "bank") > 0 then
            local ok, err = Shared.ensureBag(item)
            if not ok then return false, err end
        end
    end
    if bot.inventory.count(item) == 0 then
        local ok, err = bot.shop(shopId, map):buy(item, 1)
        if not ok then return false, err end
        local spent = 0
        while bot.inventory.count(item) == 0 and spent < 5000 do
            spent = spent + bot.wait(100)
        end
        if bot.inventory.count(item) == 0 then
            return false, tostring(item) .. " did not arrive after buying it"
        end
    end
    return true
end

local function runSteps(q, defaultMap, steps)
    for _, step in ipairs(steps) do
        if step.collect then
            local ok, err = collectMapItem(q, step.map or defaultMap, step.collect)
            if not ok then
                error(LABEL .. ": quest " .. q.id .. " " .. tostring(err), 0)
            end
        elseif step.buy then
            local ok, err = buyQuestItem(step.buy.shop, step.buy.map, step.buy.item)
            if not ok then
                error(LABEL .. ": quest " .. q.id .. " buy "
                    .. tostring(step.buy.item) .. " failed: " .. tostring(err), 0)
            end
        elseif step.update then
            setChainValue(step.update)
        else
            local map = step.map or defaultMap
            local ready, prepErr = prepareMap(map)
            if not ready then
                error(LABEL .. ": quest " .. q.id .. " " .. tostring(prepErr), 0)
            end
            local ok, err = Shared.huntItem(map, step)
            if not ok then
                error(LABEL .. ": quest " .. q.id .. " hunt "
                    .. tostring(step.item) .. " failed: " .. tostring(err), 0)
            end
        end
    end
end

local function completeQuest(id, map, steps)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    runSteps(q, map, steps or {})
    turnIn(q)
end

local function chainQuest(id)
    completeQuest(id, nil, {})
end

local function mapQuest(id, map, sends)
    completeQuest(id, map, { { collect = sends } })
end

local function mission6()
    if completedBefore(2830) then return end
    local q = accept(2830)
    if not q then return end
    local ok, err = Shared.huntItem("xantown", {
        cell = "Enter", pad = "Spawn", item = "Flare Artifact", qty = 1,
    })
    if not ok then
        error(LABEL .. ": quest 2830 hunt Flare Artifact failed: " .. tostring(err), 0)
    end
    turnIn(q)
    if engine.player.map and tostring(engine.player.map):lower() == "xantown" then
        bot.move("r12", "Left")
    end
end

local function run()
    if completedBefore(2858) then
        repairClientProgress()
        if completedBefore(2858) then
            print("J6 Saga: already complete")
            return true
        end
    end

    chainQuest(674)
    chainQuest(693)
    if not completedBefore(694) then
        visitMap("zephyrus")
        mapQuest(694, "zephyrus", { 116, 117 })
    end
    completeQuest(698, "forest", {
        { monster = "Zardman Grunt", item = "Mission 1 Item", qty = 1 },
    })
    completeQuest(699, "boxes", {
        { cell = "Boss", pad = "Left", monster = "Sneeviltron",
            item = "Mission 2 Item", qty = 1 },
    })
    if not completedBefore(1172) then
        visitMap("moonyard")
    end
    completeQuest(1171, "moonyard", {
        { monster = "Junkyard Wall", item = "Gate Unlocked", qty = 1 },
    })
    mapQuest(1172, "moonyard", { 495 })
    completeQuest(1173, "moonyardb", {
        { monster = "Robo Guard", item = "Drone Head", qty = 1 },
    })
    completeQuest(1177, "marsh2", {
        { cell = "End", pad = "Left", monster = "Lesser Shadow Serpent",
            item = "Serpent Scales", qty = 1 },
    })
    completeQuest(1178, "marsh2", {
        { monster = "Lesser Groglurk", item = "Omega Horn", qty = 1 },
    })
    chainQuest(2168)
    chainQuest(2169)
    chainQuest(2170)
    chainQuest(2171)
    completeQuest(2173, "djinn", {
        { monster = "Harpy", item = "Fanciful Feather", qty = 1 },
    })
    mission6()
    completeQuest(2831, "sandsea", {
        { update = 811 },
        { monster = "Cactus Creeper", item = "Cactus Creeper Oil", qty = 3 },
        { map = "cloister", cell = "r2", pad = "Right", item = "Acornent Oil", qty = 3 },
        { update = 1176 },
        { map = "moonyardb", cell = "r4", pad = "Left", item = "Robo Dog Oil", qty = 3 },
        { map = "farm", cell = "Crop1", pad = "Left",
            item = "Scarecrow Canola Oil", qty = 3 },
    })
    completeQuest(2832, "arcangrove", {
        { cell = "LeftBack", pad = "Left", monster = "Gorillaphant",
            item = "Bag of Peanuts", qty = 4 },
        { map = "earthstorm", cell = "r9", pad = "Left", monster = "Amethite",
            item = "Stick of Rock Candy", qty = 3 },
        { map = "palooza", cell = "Act1", pad = "Left", monster = "Tune-a-Fish",
            item = "Tune-A-Fish Tuna Can", qty = 2 },
        { map = "giant", cell = "r1", pad = "Left", item = "Bag of Pretzels", qty = 4 },
    })
    completeQuest(2833, "bamboo", {
        { cell = "r3", pad = "Left", monster = "Tanuki", item = "Umeboshi Plum", qty = 4 },
        { map = "yokaigrave", cell = "Enter2", pad = "Right", item = "Ginger", qty = 1 },
        { map = "guru", cell = "Field2", pad = "Left", item = "Peppermint Leaf", qty = 3 },
        { buy = { shop = 16, map = "yulgar", item = "Absorbent Mop" } },
    })
    if not completedBefore(2834) then
        local ok = ChronoSpan.main(2)
        if ok == false then error(LABEL .. ": ChronoSpan rank 2 failed", 0) end
        completeQuest(2834, "thespan", {
            { buy = { shop = 439, map = "thespan", item = "Comfy Pillow" } },
        })
    end
    mapQuest(2837, "hyperspace", { 1742 })
    mapQuest(2838, "hyperspace", { 1743 })
    mapQuest(2839, "hyperspace", { 1744 })
    chainQuest(2856)
    mapQuest(2840, "hyperspace", { 1745 })
    completeQuest(2841, "alley", {
        { monster = "Trash Can", item = "Recyclable Products", qty = 6 },
    })
    completeQuest(2842, "alley", {
        { monster = "Thug Bully", item = "A Lesson in Manners", qty = 4 },
    })
    completeQuest(2843, "alley", {
        { monster = "Thug Bully", item = "Stolen Donation", qty = 5 },
    })
    completeQuest(2849, "alley", {
        { monster = "Thug Boss", item = "Thug Defeated", qty = 1 },
    })
    completeQuest(2844, "alley", {
        { monster = "Security Cam", item = "Security Cam Destroyed", qty = 5 },
        { monster = "Guard Robot", item = "Destroyed Robo Guard", qty = 7 },
    })
    completeQuest(2845, "alley", {
        { monster = "Guard Dog Robot", item = "Destroyed Robo Dog", qty = 5 },
    })
    completeQuest(2846, "alley", {
        { monster = "Guard Dog Robot", item = "Mystery Key", qty = 1 },
    })
    mapQuest(2850, "hyperspace", { 1751 })
    completeQuest(2851, "alley", {
        { monster = "Thug Minion", item = "Defeat the Thug", qty = 1 },
    })
    mapQuest(2852, "hyperspace", { 1749 })
    chainQuest(2858)
    print("J6 Saga: complete")
    return true
end

M.main = run

if IS_MAIN then
    M.main()
end

return M
