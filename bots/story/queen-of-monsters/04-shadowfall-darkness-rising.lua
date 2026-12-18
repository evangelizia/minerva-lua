--- name: Shadowfall Darkness Rising
--- keywords: story, queen of monsters, shadowfall, darkness rising, shadowfallinvasion

-- Shadowfall Darkness Rising, ported from CoreQOM.ShadowfallDarknessRising.
-- Quests 5543-5557 run in shadowfallinvasion, ending at Lord Balax'el.
-- Runs Darkovia Dark Diaspora first, as Skua does. Fights with the
-- equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local DarkDiaspora = require("bots.story.queen-of-monsters.03-darkovia-dark-diaspora")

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
    if completedBefore(5557) then
        print("Queen of Monsters: Shadowfall Darkness Rising already complete")
        return
    end

    DarkDiaspora.main()

    mapItemQuest(5543, "shadowfallinvasion", { 5024 })

    completeQuest(5544, "shadowfallinvasion", {
        { monster = "Infernal Imp", item = "Infernal Imp Slain", qty = 6 },
        { monster = "Infernal Knight", item = "Infernal Knight Slain", qty = 6 },
    })

    mapItemQuest(5545, "shadowfallinvasion", { 5025, 5026 })

    killQuest(5546, "shadowfallinvasion", {
        { monster = "Infernal Imp", item = "Anti-Infernal Arrow", qty = 25 },
    })

    mapItemQuest(5547, "shadowfallinvasion", { 5027 })
    mapItemQuest(5548, "shadowfallinvasion", { 5028 })

    killQuest(5549, "shadowfallinvasion", {
        { monster = "Bone Creeper", item = "Undead Slain", qty = 10 },
    })

    mapItemQuest(5550, "shadowfallinvasion", { 5029 })

    completeQuest(5551, "shadowfallinvasion", {
        { monster = "Bone Guardian", item = "Bone Guardian Slain", qty = 1 },
        { monster = "Bone Guardian", item = "Soul Fragment Retrievement", qty = 1 },
    })

    completeQuest(5552, "shadowfallinvasion", {
        { monster = "Nethermage", item = "Nethermage Slain", qty = 4 },
        { monster = "Diabolical Scryer", item = "Diabolical Scryer Slain", qty = 4 },
        { monster = "Fallen Knight", item = "Fallen Knight Slain", qty = 4 },
    })

    mapItemQuest(5553, "shadowfallinvasion", { 5030 })
    mapItemQuest(5554, "shadowfallinvasion", { 5031 })

    mapItemQuest(5555, "shadowfallinvasion", { 5032 }, {
        { monster = "Diabolical Scryer", item = "Infernal Soul", qty = 12 },
    })

    mapItemQuest(5556, "shadowfallinvasion", { 5033 })

    killQuest(5557, "shadowfallinvasion", {
        { monster = "Lord Balax'el", item = "Balax'el Defeated", qty = 1 },
    })

    print("Queen of Monsters: Shadowfall Darkness Rising complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
