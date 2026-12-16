--- name: Seven Circles War
--- keywords: story, legion, seven circles, seven circles war, sevencircles, sevencircleswar, dage, wrath, violence, treachery

-- Seven Circles and Seven Circles War, ported from
-- Story/Legion/SevenCircles(War).cs. Quests 7968-7977 run in sevencircles,
-- then 7979-7990 in sevencircleswar. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("Seven Circles War: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("Seven Circles War: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
end

local function completeQuest(id, map, steps)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, step in ipairs(steps) do
        if step.collect then
            local collected, err = Shared.collectMapItems(map, step.collect)
            if not collected then
                error("Seven Circles War: quest " .. id .. " " .. tostring(err), 0)
            end
        else
            local ok, err = Shared.huntItem(map, step)
            if not ok then
                error("Seven Circles War: quest " .. id .. " hunt "
                    .. tostring(step.item) .. " failed: " .. tostring(err), 0)
            end
        end
    end
    turnIn(q)
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

local function mapQuest(id, map, collect)
    completeQuest(id, map, { { collect = collect } })
end

local function circles()
    if completedBefore(7977) then return true end
    print("Seven Circles War: running Seven Circles quests 7968-7977")
    killQuest(7968, "sevencircles", {
        { monster = "Limbo Guard", item = "Limbo Guards Defeated", qty = 4,
            cell = "r2", pad = "Left" },
    })
    killQuest(7969, "sevencircles", {
        { monster = "Luxuria Guard", item = "Luxuria Guards Defeated", qty = 3,
            cell = "r3", pad = "Left" },
    })
    killQuest(7970, "sevencircles", {
        { monster = "Limbo Guard", item = "Aura of Happiness", qty = 4,
            cell = "r2", pad = "Left" },
        { monster = "Limbo Guard", item = "Aura of Power", qty = 1,
            cell = "r2", pad = "Left" },
        { monster = "Luxuria Guard", item = "Aura of Pleasure", qty = 1,
            cell = "r3", pad = "Left" },
    })
    killQuest(7971, "sevencircles", {
        { monster = "Luxuria", item = "Luxuria Defeated", qty = 1,
            cell = "r4", pad = "Left" },
    })
    mapQuest(7972, "sevencircles", {
        { send = 8206, item = "Mud Collected", qty = 3 },
    })
    killQuest(7973, "sevencircles", {
        { monster = "Gluttony Guard", item = "Gluttony Guard Defeated", qty = 1 },
    })
    killQuest(7974, "sevencircles", {
        { monster = "Gluttony", item = "Gluttony Defeated", qty = 1,
            cell = "r6", pad = "Left" },
    })
    killQuest(7975, "sevencircles", {
        { monster = "Avarice Guard", item = "Avarice Guards Defeated", qty = 3 },
    })
    killQuest(7976, "sevencircles", {
        { monster = "Limbo Guard", item = "Limbo Guards Defeated", qty = 2,
            cell = "r2", pad = "Left" },
        { monster = "Luxuria Guard", item = "Lust Guards Defeated", qty = 2,
            cell = "r3", pad = "Left" },
        { monster = "Gluttony Guard", item = "Gluttony Guard Defeated", qty = 1 },
        { monster = "Avarice Guard", item = "Avarice Guards Defeated", qty = 2 },
    })
    killQuest(7977, "sevencircles", {
        { monster = "Avarice", item = "Avarice Defeated", qty = 1,
            cell = "r8", pad = "Left" },
    })
    print("Seven Circles War: Seven Circles complete")
    return true
end

-- 7980 and 7981 share slot 395 value 11 with 7979: 7979 advances the
-- story, while the other two are repeatable medal turn-ins.
local WAR_STEPS = {
    { id = 7979, kills = {
        { monster = "Wrath Guard", item = "Wrath Guards Defeated", qty = 12,
            cell = "Enter", pad = "Spawn" },
    } },
    { id = 7982, kills = {
        { monster = "Wrath", item = "Wrath Defeated", qty = 1 },
    } },
    { id = 7983, kills = {
        { monster = "Heresy Guard", item = "Heresy Guards Defeated", qty = 12,
            cell = "r7", pad = "Left" },
    } },
    { id = 7984, kills = {
        { monster = "Violence's Gatekeeper", item = "Gatekeeper of Violence Defeated",
            qty = 1 },
    } },
    { id = 7985, kills = {
        { monster = "Violence Guard", item = "Violence Guards Defeated", qty = 12,
            cell = "r9", pad = "Left" },
    } },
    { id = 7986, kills = {
        { monster = "Geryon", item = "Geryon Defeated", qty = 1 },
    } },
    { id = 7987, kills = {
        { monster = "Violence", item = "Violence Defeated", qty = 1 },
    } },
    { id = 7988, kills = {
        { monster = "Treachery Guard", item = "Treachery Guards Defeated", qty = 12,
            cell = "r13", pad = "Left" },
    } },
    { id = 7989, kills = {
        { monster = "Treachery", item = "Treachery Defeated", qty = 1 },
    } },
    { id = 7990, kills = {
        { monster = "The Beast", item = "The Beast Defeated", qty = 1,
            cell = "r17", pad = "Left" },
    } },
}

local function circlesWar(opts)
    opts = opts or {}
    local through = opts.through or (opts.excludeBoss and 7989 or 7990)
    local valid = false
    for _, step in ipairs(WAR_STEPS) do
        if step.id == through then
            valid = true
            break
        end
    end
    if not valid then
        error("Seven Circles War: no war quest " .. tostring(through), 0)
    end
    if completedBefore(through) then
        print("Seven Circles War: already complete")
        return true
    end
    if not circles() then return false end
    print("Seven Circles War: running Seven Circles War quests through " .. through)
    for _, step in ipairs(WAR_STEPS) do
        killQuest(step.id, "sevencircleswar", step.kills)
        if step.id == through then break end
    end
    if through == 7990 then
        print("Seven Circles War: complete")
    else
        print("Seven Circles War: complete through quest " .. through)
    end
    return true
end

function M.circles()
    return circles()
end

function M.circlesWar(opts)
    return circlesWar(opts)
end

M.main = function(opts)
    return circlesWar(opts)
end

if IS_MAIN then
    M.main()
end

return M
