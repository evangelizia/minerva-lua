--- name: Doomwood Paladin's Trial
--- keywords: story, queen of monsters, doomwood, paladin trial, doompally, skeletal subjugator

-- Doomwood Paladin's Trial, ported from CoreQOM.DoomwoodPaladinsTrial.
-- Quests 5404-5416 run in doompally, ending at the Skeletal Subjugator.
-- Fights with the equipped class.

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
    if completedBefore(5416) then
        print("Queen of Monsters: Doomwood Paladin's Trial already complete")
        return
    end

    if not completedBefore(5404) then
        local q = accept(5404)
        if q then
            if bot.inventory.count("Blessed Coffee of the Lightguard") < 1 then
                bot.drop.add("Blessed Coffee of the Lightguard")
                completeQuest(5405, "sandsea", {
                    { monster = "Oasis Monkey", item = "Pally Luwak Beans", qty = 1 },
                })
            end
            turnIn(q)
        end
    end

    killQuest(5406, "doompally", {
        { monster = "Doomwood Ectomancer", item = "Ectomancer Slain", qty = 7 },
    })
    killQuest(5407, "doompally", {
        { monster = "Doomwood Soldier", item = "Doomwood Soldier Slain", qty = 7 },
    })
    killQuest(5408, "doompally", {
        { monster = "Doomwood Ectomancer", item = "Folded Note", qty = 1 },
    })

    mapItemQuest(5409, "doompally", { 4758 })

    mapItemQuest(5410, "doompally", { 4759 }, {
        { monster = "Doomwood Bonemuncher", item = "Thicket Monsters Slain", qty = 8 },
    })

    mapItemQuest(5411, "doompally", { 4761, 4760 })

    killQuest(5412, "doompally", {
        { monster = "Doomwood Treeant", item = "Sagemoss", qty = 6 },
    })
    killQuest(5413, "doompally", {
        { monster = "Doomwood Ectomancer", item = "Ghostly Fire", qty = 4 },
    })
    killQuest(5414, "doompally", {
        { monster = "Doomwood Bonemuncher", item = "Cursed Skulls", qty = 10 },
    })

    mapItemQuest(5415, "doompally", { 4762 })

    killQuest(5416, "doompally", {
        { monster = "Skeletal Subjugator", item = "Emily's Necklace", qty = 1 },
    })

    print("Queen of Monsters: Doomwood Paladin's Trial complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
