--- name: Third Spell
--- keywords: story, third spell, thirdspell, heart of the sun, mana token, sun token, solar incarnation

-- Third Spell, ported from Story/ThirdSpell.cs. The full story is
-- quests 4474-4493 through doomwood and thirdspell; every quest
-- consumes the previous token (Brainz n' Eggs, Mana Tokens I-XI,
-- Sun Tokens I-VIII) and pays the next. M.main runs the whole
-- story (4493 deposits the Heart for Sun Token VIII, so a finished
-- story no longer holds it). M.heartOfTheSun is Skua's
-- StoryLine(true) ladder for forging: it stops at Heart of the
-- Sun (4491) and is exported for the Lament forge quest, which
-- needs the Heart itself. Fights use the equipped class; Skua's
-- Farm/Solo swaps are not ported, so bring a solo-capable class
-- for Solar Incarnation and the Living Fire cells.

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
        error("ThirdSpell: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("ThirdSpell: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("ThirdSpell: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("ThirdSpell: " .. tostring(err), 0) end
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
        local ok, err = Shared.huntItem(map, need, { timeout = false })
        if not ok then
            error("ThirdSpell: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("ThirdSpell: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

-- The story in order, as Skua's QuestLogic runs it. Map-item
-- quests carry their sends; kill quests carry hunt steps.
local QUESTS = {
    { id = 4474, map = "doomwood", kills = {
        { monster = "Doomwood Treeant", item = "Braaaainz", qty = 10 },
    } },
    { id = 4475, map = "thirdspell", kills = {
        { monster = "Mana Phoenix", item = "Mana Plane Monster Defeated", qty = 12 },
    } },
    { id = 4476, map = "thirdspell", kills = {
        { monster = "Mana Phoenix", item = "Proxy Eggs", qty = 8 },
    } },
    { id = 4477, map = "thirdspell", sends = { 3668 } },
    { id = 4478, map = "thirdspell", kills = {
        { monster = "Mana Phoenix", item = "Elemental Pathway Cleared", qty = 20 },
    } },
    { id = 4479, map = "thirdspell", kills = {
        { monster = "Mana Phoenix", item = "Green Eye", qty = 5 },
    } },
    { id = 4480, map = "thirdspell", sends = { 3671 } },
    { id = 4481, map = "thirdspell", sends = { 3675 } },
    { id = 4482, map = "thirdspell", kills = {
        { monster = "Mana Phoenix", item = "Abducted Mana Phoenix", qty = 1 },
    } },
    { id = 4483, map = "thirdspell", sends = { 3672 } },
    { id = 4484, map = "thirdspell", kills = {
        { monster = "Great Solar Elemental",
          item = "Great Solar Elemental Defeated", qty = 1 },
    } },
    { id = 4485, map = "thirdspell", kills = {
        { monster = "Mana Phoenix", item = "Mana Phoenix Egg", qty = 7 },
    } },
    { id = 4486, map = "thirdspell", kills = {
        { monster = "Great Solar Elemental",
          item = "Great Solar Elemental Defeated Again", qty = 1 },
    } },
    { id = 4487, map = "thirdspell", sends = { 3673 } },
    { id = 4488, map = "thirdspell", kills = {
        { cell = "r12", pad = "Left", monster = "Living Fire",
          item = "Sun Monster Ember", qty = 15 },
    } },
    { id = 4489, map = "thirdspell", kills = {
        { monster = "Sun Flare", item = "Sun Flare Defeated", qty = 10 },
        { cell = "r12", pad = "Left", monster = "Living Fire",
          item = "Living Fire Defeated", qty = 5 },
    } },
    { id = 4490, map = "thirdspell", sends = { 3674 } },
    { id = 4491, map = "thirdspell", kills = {
        { monster = "Solar Incarnation", item = "Heart of the Sun Received", qty = 1 },
    } },
    { id = 4492, map = "thirdspell", sends = { 3676 } },
    { id = 4493, map = "thirdspell", sends = { 3677 } },
}

local function runQuest(entry)
    if entry.sends then
        mapItemQuest(entry.id, entry.map, entry.sends)
    else
        killQuest(entry.id, entry.map, entry.kills)
    end
end

local function questEntry(id)
    for _, entry in ipairs(QUESTS) do
        if entry.id == id then return entry end
    end
    return nil
end

-- Token ladder for the Heart: each quest consumes the previous
-- token, so only the latest earned token is held. Find the
-- deepest token owned and resume from the next quest, as
-- Skua's nested cascade does.
local TOKEN_LADDER = {
    { token = "Brainz n' Eggs", quest = 4474 },
    { token = "Mana Token I", quest = 4475 },
    { token = "Mana Token II", quest = 4476 },
    { token = "Mana Token III", quest = 4477 },
    { token = "Mana Token IV", quest = 4478 },
    { token = "Mana Token V", quest = 4479 },
    { token = "Mana Token VI", quest = 4480 },
    { token = "Mana Token VII", quest = 4481 },
    { token = "Mana Token VIII", quest = 4482 },
    { token = "Mana Token IX", quest = 4483 },
    { token = "Mana Token X", quest = 4484 },
    { token = "Mana Token XI", quest = 4485 },
    { token = "Sun Token I", quest = 4486 },
    { token = "Sun Token II", quest = 4487 },
    { token = "Sun Token III", quest = 4488 },
    { token = "Sun Token IV", quest = 4489 },
    { token = "Sun Token V", quest = 4490 },
    { token = "Heart of the Sun", quest = 4491 },
}

function M.heartOfTheSun()
    if bot.inventory.owns("Heart of the Sun") then
        print("ThirdSpell: Heart of the Sun already owned")
        return true
    end
    local startAt = 1
    for i = #TOKEN_LADDER, 1, -1 do
        if bot.inventory.owns(TOKEN_LADDER[i].token) then
            startAt = i + 1
            break
        end
    end
    for i = startAt, #TOKEN_LADDER do
        local step = TOKEN_LADDER[i]
        print("ThirdSpell: Token: " .. step.token)
        runQuest(questEntry(step.quest))
    end
    local owned = bot.inventory.owns("Heart of the Sun")
    print("ThirdSpell: Heart of the Sun " .. (owned and "acquired" or "not acquired"))
    return owned
end

local function run()
    if bot.inventory.count("Sun Token VIII") >= 1 or completedBefore(4493) then
        print("ThirdSpell: already complete")
        return
    end
    for _, entry in ipairs(QUESTS) do
        runQuest(entry)
    end
    print("ThirdSpell: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
