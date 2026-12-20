--- name: UnderGround Lab Story
--- keywords: story, underground lab, undergroundlab, undergroundlabb, brutal intruder, ultra brutalcorn

-- UnderGround Lab Story, ported from Story/UnderGroundLab.cs: quests
-- 3148-3157 on slot 135. Clear the lab's five rooms, place the hallway
-- detectors across both maps, then silence the labb horrors up to the
-- Ultra Brutalcorn. Turn-in lists are read from the quest data at runtime;
-- map item sends and monster names are Skua's. Skua's EquipClass(Farm/
-- Solo) swaps are not ported, as in the other story ports: fights use the
-- equipped class. Slot values and turn-ins verified live against the
-- server.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local LABEL = "UnderGround Lab Story"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error(LABEL .. ": quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    if q and q.isAccepted and not q.isAccepted() then
        error(LABEL .. ": quest " .. id
            .. " accept did not stick (not accepted server-side)", 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error(LABEL .. ": turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error(LABEL .. ": quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function turninNeeds(id)
    local quest = bot.quest(id)
    local known, why = quest.ensureKnown()
    if not known then
        error(LABEL .. ": quest " .. id .. " did not load: " .. tostring(why), 0)
    end
    local data = quest.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        error(LABEL .. ": quest " .. id .. " has no turn-in requirements", 0)
    end
    return needs
end

local function needById(id, itemId)
    for _, need in ipairs(turninNeeds(id)) do
        if need.item == itemId then return need end
    end
    error(LABEL .. ": quest " .. id .. " turn-in has no item " .. itemId, 0)
end

-- A single-monster kill quest: the drops come from the quest's turn-in
-- definition instead of hardcoded item names.
local function killQuest(id, monster)
    local steps = {}
    for _, need in ipairs(turninNeeds(id)) do
        steps[#steps + 1] = {
            monster = monster,
            item = need.item,
            qty = need.qty or 1,
        }
    end
    completeQuest(id, "undergroundlabb", steps)
end

-- Send every node in a room until its turn-in items land: the sends do not
-- pair one-to-one with the items they grant.
local function collectSends(id, map, sends, items, label)
    local ok, err = Shared.collectSends(map, sends, items)
    if not ok then
        error(LABEL .. ": quest " .. id .. " " .. label .. " failed: "
            .. tostring(err), 0)
    end
end

-- Hunt for the Brutal Intruder (3148): five room nodes in undergroundlab.
local function clearedRooms()
    if completedBefore(3148) then return end

    local q = accept(3148)
    if not q then return end
    collectSends(3148, "undergroundlab",
        { 2144, 2145, 2146, 2147, 2148 }, turninNeeds(3148), "room clears")
    turnIn(q)
end

-- Brutal Detection Desired (3149): the lobby and war room detectors are
-- placed from undergroundlab, the hallway detectors from undergroundlabb.
local function detectorsPlaced()
    if completedBefore(3149) then return end

    local labItems = { needById(3149, 20584), needById(3149, 20585) }
    local hallItems = { needById(3149, 20586), needById(3149, 20587) }
    local q = accept(3149)
    if not q then return end
    collectSends(3149, "undergroundlab", { 2150, 2151 }, labItems,
        "lab detectors")
    collectSends(3149, "undergroundlabb", { 2152, 2153 }, hallItems,
        "hallway detectors")
    turnIn(q)
end

local function run()
    if completedBefore(3157) then
        print(LABEL .. ": already complete")
        return true
    end

    -- Skua registers the essence drop for the whole run; the story quests
    -- never turn it in, but labb mobs drop it and keeping it is free.
    bot.drop.add("Unicorn Essence")

    clearedRooms()
    detectorsPlaced()

    killQuest(3150, "Green Screamer")
    killQuest(3151, "Soundbooth Horror")
    killQuest(3152, "Closet Skeleton")
    killQuest(3153, "Server Gremlin")
    killQuest(3154, "Window")
    killQuest(3155, "Invisible Ninjas")
    killQuest(3156, "Rabid Server Hamster")
    killQuest(3157, "Ultra Brutalcorn")

    print(LABEL .. ": complete")
    return true
end

M.main = run

if IS_MAIN then
    M.main()
end

return M
