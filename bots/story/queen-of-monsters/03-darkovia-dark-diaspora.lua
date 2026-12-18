--- name: Darkovia Dark Diaspora
--- keywords: story, queen of monsters, darkovia, dark diaspora, safiriainvasion, lycaninvasion

-- Darkovia Dark Diaspora, ported from CoreQOM.DarkoviaDarkDiaspora.
-- Quests 5487-5503 run through the Darkovia, Safiria and Lycan
-- invasions, ending at Noddharath. Fights with the equipped class.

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
    if completedBefore(5503) then
        print("Queen of Monsters: Darkovia Dark Diaspora already complete")
        return
    end

    completeQuest(5487, "darkoviainvasion", {
        { monster = "Underworld Hound", item = "Underworld Hound Slain", qty = 5 },
        { monster = "Infernal Imp", item = "Infernal Imp Slain", qty = 5 },
    })

    mapItemQuest(5488, "darkoviainvasion", { 4905 })

    killQuest(5489, "darkoviainvasion", {
        { monster = "Grievous Fiend", item = "Grievous Fiend Defeated", qty = 1 },
    })

    mapItemQuest(5490, "safiriainvasion", { 4904 })

    completeQuest(5491, "safiriainvasion", {
        { monster = "Fallen Knight", item = "Fallen Knights Slain", qty = 5 },
        { monster = "Infernal Knight", item = "Infernal Knights Slain", qty = 5 },
    })

    mapItemQuest(5492, "safiriainvasion", { 4895, 4896 })
    mapItemQuest(5493, "safiriainvasion", { 4897 })

    mapItemQuest(5494, "safiriainvasion", { 4898, 4899 }, {
        { monster = "Blood Maggot", item = "Maggot Blood", qty = 6 },
    })

    killQuest(5495, "safiriainvasion", {
        { monster = "Ma'alech", item = "Ma'alech Defeated", qty = 1 },
    })

    mapItemQuest(5496, "lycaninvasion", { 4900 })

    completeQuest(5497, "lycaninvasion", {
        { monster = "Infernal Knight", item = "Celestial Spear", qty = 6 },
        { monster = "Fallen Knight", item = "Celestial Lightblade", qty = 6 },
    })

    killQuest(5498, "lycaninvasion", {
        { monster = "Dire Wolf", item = "Dire Wolf Rescued", qty = 8 },
    })

    mapItemQuest(5499, "lycaninvasion", { 4901, 4903 })

    killQuest(5500, "lycaninvasion", {
        { monster = "Lord Balax'el", item = "Lord Balax'el Defeated", qty = 1 },
    })

    mapItemQuest(5501, "safiriainvasion", { 4902 }, {
        { monster = "Fallen Knight", item = "Infernals Slain", qty = 5 },
    })

    completeQuest(5502, "safiriainvasion", {
        { monster = "Shadow Imp", item = "Shadow Imp Slain", qty = 8 },
        { monster = "Revenant", item = "Revenant Slain", qty = 8 },
    })

    killQuest(5503, "safiriainvasion", {
        { monster = "Noddharath", item = "Noddharath Slain", qty = 1 },
    })

    print("Queen of Monsters: Darkovia Dark Diaspora complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
