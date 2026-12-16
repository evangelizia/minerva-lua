--- name: Legion Fealty 2
--- keywords: legion, revenant, fealty, conquest wreath, class, lr

-- Legion Fealty 2 (quest 6898): the Conquest Wreath farm, ported from
-- CoreLR.ConquestWreath. Completes Legion Fealty 1 once when the account has
-- not done it yet, joins the Legion, sets quest 4614's chain value the way
-- Skua does, then turns the quest in until the bag holds 6 wreaths, the
-- amount Legion Fealty 4 asks for. Fights with whichever class is equipped.

local IS_MAIN = bot.isMain()

local M = {}
local DEFAULT_QUANT = 6
local QUEST = 6898
local WREATH = "Conquest Wreath"
local UNLOCK_QUEST = 4614
local bankLoaded = false

local JoinLegion = require("bots.join-legion")
local Fealty1 = require("bots.class.legion-revenant.legion-fealty-1")

local MATERIALS = {
    { item = "Ancient Cohort Conquered", qty = 400, map = "mummies", cell = "Enter",
        pad = "Spawn" },
    { item = "Grim Cohort Conquered", qty = 400, map = "doomvault", cell = "r1",
        pad = "Right" },
    { item = "Pirate Cohort Conquered", qty = 400, map = "wrath", cell = "r5",
        pad = "Left" },
    { item = "Battleon Cohort Conquered", qty = 400, map = "doomwar", cell = "r6",
        pad = "Left" },
    { item = "Mirror Cohort Conquered", qty = 400, map = "overworld", cell = "Enter",
        pad = "Spawn" },
    { item = "Darkblood Cohort Conquered", qty = 400, map = "deathpits", cell = "r1",
        pad = "Left" },
    { item = "Vampire Cohort Conquered", qty = 400, map = "maxius", cell = "r2",
        pad = "Left" },
    { item = "Spirit Cohort Conquered", qty = 400, map = "curseshore", cell = "Enter",
        pad = "Spawn" },
    { item = "Dragon Cohort Conquered", qty = 400, map = "dragonbone", cell = "Enter",
        pad = "Spawn" },
    { item = "Doomwood Cohort Conquered", qty = 400, map = "doomwood", cell = "r6",
        pad = "Right" },
}

local function lower(text)
    return tostring(text or ""):lower()
end

local function qtyIn(list, name)
    local wanted = lower(name)
    local total = 0
    for _, row in pairs(list or {}) do
        if lower(row.name) == wanted then total = total + (row.qty or 1) end
    end
    return total
end

local function bagQty(name)
    return qtyIn(engine.inventory.items, name)
end

local function wreaths()
    return bagQty(WREATH)
end

local function ensureBank()
    if bankLoaded then return end
    bankLoaded = true
    bot.inventory.bankLoad()
end

local function bankQty(name)
    return qtyIn(engine.inventory.bank, name)
end

local function withdrawWreaths()
    ensureBank()
    local stored = bankQty(WREATH)
    if stored > 0 then
        print("Legion Fealty 2: withdrawing " .. stored .. " from the bank")
        bot.inventory.bankWithdraw(WREATH)
        local spent = 0
        while bankQty(WREATH) > 0 and spent < 5000 do
            spent = spent + bot.wait(250)
        end
    end
end

-- Skua sends UpdateQuest(4614) before the loop. Only move the chain forward.
local function updateUnlock()
    local q = bot.quest(UNLOCK_QUEST)
    local known, why = q.ensureKnown()
    if not known then
        print("Legion Fealty 2: quest " .. UNLOCK_QUEST .. " did not load: " .. tostring(why))
        return false
    end
    local data = q.data()
    if not data or not data.slot or not data.value then
        print("Legion Fealty 2: quest " .. UNLOCK_QUEST .. " has no chain slot")
        return false
    end
    if bot.questValue(data.slot) >= data.value then return true end
    engine.send("updateQuest", data.slot, data.value)
    local spent = 0
    while bot.questValue(data.slot) < data.value and spent < 3000 do
        spent = spent + bot.wait(100)
    end
    if bot.questValue(data.slot) < data.value then
        print("Legion Fealty 2: quest " .. UNLOCK_QUEST .. " chain value did not update")
    end
    return true
end

local function completedBefore(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return false end
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return false end
    return bot.questValue(data.slot) >= (data.value or 0)
end

local function prepare()
    if not Fealty1.completeOnce() then
        print("Legion Fealty 2: Legion Fealty 1 did not complete, cannot unlock quest "
            .. QUEST)
        return false
    end
    if not JoinLegion.join() then
        print("Legion Fealty 2: join the Legion first (see above), then run this again")
        return false
    end
    if not updateUnlock() then return false end
    local drops = { WREATH }
    for _, req in ipairs(MATERIALS) do drops[#drops + 1] = req.item end
    bot.drop.add(drops)
    return true
end

local checkpointArea

local function hunt(req)
    local arrived = bot.travel(req.map, req.cell, req.pad)
    if arrived == false then
        print("Legion Fealty 2: could not enter " .. req.map .. " " .. req.cell)
        return false
    end
    local area = engine.player.area
    if area and area ~= checkpointArea then
        checkpointArea = area
        bot.checkpoint()
    end
    local ok, err = bot.hunt(req.item, req.qty,
        { map = req.map, monster = req.monster, timeout = false })
    if not ok then
        print("Legion Fealty 2: hunt " .. req.item .. " failed: " .. tostring(err))
    end
    return ok
end

local function runQuestOnce()
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        print("Legion Fealty 2: quest " .. QUEST .. " did not load: " .. tostring(why))
        return false
    end
    local accepted, acceptErr = q.accept()
    if not accepted then
        print("Legion Fealty 2: quest " .. QUEST .. " did not accept: " .. tostring(acceptErr))
        return false
    end
    for _, req in ipairs(MATERIALS) do
        if not hunt(req) then return false end
    end
    local before = wreaths()
    local turned, turnErr = q.turnIn()
    if not turned then
        print("Legion Fealty 2: quest " .. QUEST .. " turn-in failed: " .. tostring(turnErr))
        return false
    end
    return true, before
end

local function turnInWreath()
    local ran, before = runQuestOnce()
    if not ran then return false end
    local spent = 0
    while wreaths() <= before and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if wreaths() <= before then
        print("Legion Fealty 2: Conquest Wreath did not arrive after the turn-in")
        return false
    end
    return true
end

function M.completeOnce()
    if completedBefore(QUEST) then return true end
    if not prepare() then return false end
    print("Legion Fealty 2: completing quest " .. QUEST .. " once")
    if not runQuestOnce() then return false end
    local spent = 0
    while not completedBefore(QUEST) and spent < 3000 do
        spent = spent + bot.wait(100)
    end
    if not completedBefore(QUEST) then
        print("Legion Fealty 2: quest " .. QUEST .. " did not mark as completed")
        return false
    end
    return true
end

function M.conquestWreath(quant, opts)
    quant = quant or DEFAULT_QUANT
    withdrawWreaths()
    if wreaths() >= quant then
        print("Legion Fealty 2: already holding " .. wreaths() .. " (target " .. quant .. ")")
        return true
    end
    if not prepare() then return false end
    print("Legion Fealty 2: farming to " .. quant .. " (holding " .. wreaths() .. ")")
    while wreaths() < quant do
        if not turnInWreath() then return false end
        print("Legion Fealty 2: " .. wreaths() .. "/" .. quant)
    end
    print("Legion Fealty 2: " .. wreaths() .. "/" .. quant .. " reached")
    return true
end

M.main = M.conquestWreath

if IS_MAIN then
    M.main()
end

return M
