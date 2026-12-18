--- name: Astravia Judgement
--- keywords: story, elegy of madness, darkon, astravia, judgement, judge

-- Astravia Judgement, ported from CoreAstravia.AstraviaJudgement.
-- Quests 8386-8395 in Astravia Judgement. Fights with the
-- equipped class; Skua's Solo class swap before 8395 is not
-- ported.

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
        error("AstraviaJudgement: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("AstraviaJudgement: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("AstraviaJudgement: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("AstraviaJudgement: " .. tostring(err), 0) end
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
            error("AstraviaJudgement: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("AstraviaJudgement: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(8395) then
        print("AstraviaJudgement: already complete")
        return
    end

    mapItemQuest(8386, "astraviajudge", { 9275 })
    killQuest(8387, "astraviajudge", {
        { monster = "Hand", item = "Hands Slapped", qty = 8 },
    })
    killQuest(8388, "astraviajudge", {
        { monster = "Trumpeter", item = "Trumpeter Silenced", qty = 8 },
    })
    killQuest(8389, "astraviajudge", {
        { cell = "r4", pad = "Left", monster = "Juror",
          item = "Jurors Repelled", qty = 9 },
    })
    mapItemQuest(8390, "astraviajudge", { 9276 }, {
        { monster = "Trumpeter", item = "Horns Crushed", qty = 9 },
    })
    mapItemQuest(8391, "astraviajudge", { 9277 }, {
        { monster = "Hand", item = "Hands Impaled", qty = 8 },
    })
    killQuest(8392, "astraviajudge", {
        { monster = "Trumpeter", item = "Trumpeters Disrupted", qty = 9 },
    })
    killQuest(8393, "astraviajudge", {
        { cell = "r4", pad = "Left", monster = "Juror",
          item = "Jurors Shoved", qty = 9 },
    })
    mapItemQuest(8394, "astraviajudge", { 9278 }, {
        { monster = "Shades", item = "Shades Dispelled", qty = 1 },
    })
    killQuest(8395, "astraviajudge", {
        { monster = "La", item = "La Defeated", qty = 1 },
    })
    print("AstraviaJudgement: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
