--- name: Bacon Cat Fortress
--- keywords: story, throne of darkness, bacon cat fortress, baconcat, ziri, kitty boo boo

-- Bacon Cat Fortress, ported from CoreToD.BaconCatFortress.
-- Quests 5087-5108 clean up Yulgar's, raid the beach and
-- stop hitting yourself.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local POTION_SHOP = 2467
local POTION_NAME = "Bananach's Last Will"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("BaconCat: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("BaconCat: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("BaconCat: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
        hunt_first = true,
    })
    if not ok then error("BaconCat: " .. tostring(err), 0) end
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
            error("BaconCat: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("BaconCat: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end




-- Chain quests whose item arrives on accept (offerings, arena tokens):
-- wait for readiness instead of turning in blind.
local function offeringQuest(id)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= 30000 then
            error("BaconCat: quest " .. id .. " never became ready", 0)
        end
        bot.wait(250)
    end
    turnIn(q)
end

local function run()
    if completedBefore(5108) then
        print("BaconCat: already complete")
        return
    end

    mapItemQuest(5087, "baconcat", { 4466 })
    killQuest(5088, "baconcat", {
        { monster = "Yulgar Regular", item = "Yulgar Regular KO'd", qty = 8 },
    })
    mapItemQuest(5089, "baconcat", { 4467 }, {
        { monster = "Yulgar Regular", item = "Plunger", qty = 1 },
    })
    killQuest(5090, "baconcat", {
        { monster = "Slime", item = "Monster Defeated", qty = 8 },
    })
    mapItemQuest(5091, "baconcat", { 4473 })
    killQuest(5092, "baconcat", {
        { monster = "Baconcatzard", item = "Bacon!", qty = 5 },
        { monster = "Pizzacatzard", item = "Pizza!", qty = 5 },
    })
    killQuest(5093, "baconcat", {
        { item = "Scary Face Paint!", qty = 10 },
        { item = "Honking Clown Nose", qty = 3 },
        { item = "Rainbow Wig", qty = 3 },
    })
    mapItemQuest(5094, "baconcat", { 4468 })
    killQuest(5095, "baconcat", {
        { monster = "Fart Elemental", item = "Fart Elemental: Wafted", qty = 4 },
        { monster = "Litter Elemental", item = "Litter Elemental: Scooped", qty = 4 },
    })
    killQuest(5096, "baconcat", {
        { item = "Boxes Smashed", qty = 5 },
        { monster = "King Strong", item = "King Strong Defeated", qty = 1 },
        { item = "Princess Mogline Saved", qty = 1 },
    })
    mapItemQuest(5097, "baconcat", { 4469 })
    killQuest(5098, "baconcat", {
        { item = "Oopy Defeated", qty = 1 },
        { item = "Bloopy Defeated", qty = 1 },
        { item = "Hoopy Defeated", qty = 1 },
        { item = "Frood Defeated", qty = 1 },
    })
    killQuest(5099, "baconcat", {
        { cell = "r12", pad = "Left", monster = "Red Shell Turtle",
          item = "Turtle Shells", qty = 5 },
        { cell = "r12", pad = "Left", monster = "Snapper Shrub",
          item = "Power Flower", qty = 3 },
    })
    killQuest(5100, "baconcat", {
        { monster = "Horcio", item = "Horcio Defeated", qty = 1 },
    })
    killQuest(5109, "baconcat", {
        { monster = "Corn Minion", item = "Corn Minion Popped", qty = 9 },
    })
    killQuest(5110, "baconcat", {
        { monster = "Non-GMO Brutalcorn", item = "Non-GMO Brutalcorn Defeated", qty = 1 },
    })
    mapItemQuest(5101, "baconcat", { 4470 })
    killQuest(5102, "baconcat", {
        { monster = "Scent Trail", item = "Smell of Freedom", qty = 6 },
    })
    killQuest(5103, "baconcat", {
        { monster = "Buttermancer", item = "Pat of Butter", qty = 5 },
        { monster = "Potato Knight", item = "Scoop of Potatoes", qty = 5 },
    })
    killQuest(5104, "baconcat", {
        { monster = "King of the Unbread", item = "Turn Unbread", qty = 1 },
    })
    killQuest(5105, "baconcat", {
        { monster = "Chainsaw Actor", item = "Cardboard Chainsaw Prop", qty = 6 },
    })
    killQuest(5106, "baconcat", {
        { monster = "Paladin Actor", item = "Paladin Given a Wedgie", qty = 8 },
    })
    killQuest(5107, "baconcat", {
        { monster = "Kitty Boo Boo", item = "Kitty Boo Boo Put Back In The Carrier", qty = 1 },
    })
    killQuest(5108, "baconcatyou", {
        { cell = "Enter", pad = "Spawn", item = "Defeated YOURSELF!", qty = 1 },
    })
    print("BaconCat: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
