--- name: Legion Fealty 1
--- keywords: legion, revenant, fealty, spellscroll, class, evil, lr

-- Legion Fealty 1 (quest 6897): the Revenant's Spellscroll farm, ported from
-- CoreLR.RevenantSpellscroll. Joins the Legion and farms Evil to rank 10, the
-- quest's requirement, sets quest 2060's chain value the way Skua does before
-- the necrodungeon hunt, then turns the quest in until the bag holds 20
-- Spellscrolls, the item's stack cap. Fights with whichever class is equipped.

local IS_MAIN = bot.isMain()

local M = {}
local DEFAULT_QUANT = 20
local QUEST = 6897
local SPELLSCROLL = "Revenant's Spellscroll"
local EVIL_RANK = 10
local DOOMWOOD_QUEST = 2060
local bankLoaded = false

local JoinLegion = require("bots.join-legion")
local Evil = require("bots.rep.evil")

local MATERIALS = {
    { item = "Aeacus Empowered", qty = 50, map = "judgement", cell = "r10a",
        pad = "Left", monster = "Ultra Aeacus" },
    { item = "Tethered Soul", qty = 300, map = "revenant", cell = "r2", pad = "Left" },
    { item = "Darkened Essence", qty = 500, map = "shadowrealmpast", cell = "Enter",
        pad = "Spawn" },
    { item = "Dracolich Contract", qty = 1000, map = "necrodungeon", cell = "r22",
        pad = "Down" },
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

local function spellscrolls()
    return bagQty(SPELLSCROLL)
end

local function ensureBank()
    if bankLoaded then return end
    bankLoaded = true
    bot.inventory.bankLoad()
end

local function bankQty(name)
    return qtyIn(engine.inventory.bank, name)
end

local function withdrawSpellscrolls()
    ensureBank()
    local stored = bankQty(SPELLSCROLL)
    if stored > 0 then
        print("Legion Fealty 1: withdrawing " .. stored .. " from the bank")
        bot.inventory.bankWithdraw(SPELLSCROLL)
        local spent = 0
        while bankQty(SPELLSCROLL) > 0 and spent < 5000 do
            spent = spent + bot.wait(250)
        end
    end
end

local function evilRanked()
    if bot.faction("Evil").rank >= EVIL_RANK then return true end
    if not Evil.main(EVIL_RANK) then return false end
    return bot.faction("Evil").rank >= EVIL_RANK
end

-- Skua sends UpdateQuest(2060) before the hunt; the Dracolich Contract part of
-- necrodungeon expects that Doomwood chain point. Only move it forward.
local function updateDoomwood()
    local q = bot.quest(DOOMWOOD_QUEST)
    local known, why = q.ensureKnown()
    if not known then
        print("Legion Fealty 1: quest " .. DOOMWOOD_QUEST .. " did not load: " .. tostring(why))
        return false
    end
    local data = q.data()
    if not data or not data.slot or not data.value then
        print("Legion Fealty 1: quest " .. DOOMWOOD_QUEST .. " has no chain slot")
        return false
    end
    if bot.questValue(data.slot) >= data.value then return true end
    engine.send("updateQuest", data.slot, data.value)
    local spent = 0
    while bot.questValue(data.slot) < data.value and spent < 3000 do
        spent = spent + bot.wait(100)
    end
    if bot.questValue(data.slot) < data.value then
        print("Legion Fealty 1: quest " .. DOOMWOOD_QUEST .. " chain value did not update")
    end
    return true
end

local function completedBefore(id)
    local q = bot.quest(id)
    local known = q.ensureKnown()
    if not known then return false end
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return false end
    return bot.questValue(data.slot) >= (data.value or 0)
end

local function prepare()
    if not JoinLegion.join() then
        print("Legion Fealty 1: join the Legion first (see above), then run this again")
        return false
    end
    if not evilRanked() then
        print("Legion Fealty 1: Evil reputation did not reach rank " .. EVIL_RANK)
        return false
    end
    if not updateDoomwood() then return false end
    bot.drop.add({ "Aeacus Empowered", "Tethered Soul", "Darkened Essence",
        "Dracolich Contract", SPELLSCROLL })
    return true
end

local checkpointArea

local function hunt(req)
    local arrived = bot.travel(req.map, req.cell, req.pad)
    if arrived == false then
        print("Legion Fealty 1: could not enter " .. req.map .. " " .. req.cell)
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
        print("Legion Fealty 1: hunt " .. req.item .. " failed: " .. tostring(err))
    end
    return ok
end

local function runQuestOnce()
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        print("Legion Fealty 1: quest " .. QUEST .. " did not load: " .. tostring(why))
        return false
    end
    local accepted, acceptErr = q.accept()
    if not accepted then
        print("Legion Fealty 1: quest " .. QUEST .. " did not accept: " .. tostring(acceptErr))
        return false
    end
    for _, req in ipairs(MATERIALS) do
        if not hunt(req) then return false end
    end
    local before = spellscrolls()
    local turned, turnErr = q.turnIn()
    if not turned then
        print("Legion Fealty 1: quest " .. QUEST .. " turn-in failed: " .. tostring(turnErr))
        return false
    end
    return true, before
end

local function turnInSpellscroll()
    local ran, before = runQuestOnce()
    if not ran then return false end
    local spent = 0
    while spellscrolls() <= before and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if spellscrolls() <= before then
        print("Legion Fealty 1: Revenant's Spellscroll did not arrive after the turn-in")
        return false
    end
    return true
end

function M.completeOnce()
    if completedBefore(QUEST) then return true end
    if not prepare() then return false end
    print("Legion Fealty 1: completing quest " .. QUEST .. " once")
    if not runQuestOnce() then return false end
    local spent = 0
    while not completedBefore(QUEST) and spent < 3000 do
        spent = spent + bot.wait(100)
    end
    if not completedBefore(QUEST) then
        print("Legion Fealty 1: quest " .. QUEST .. " did not mark as completed")
        return false
    end
    return true
end

function M.revenantSpellscroll(quant, opts)
    quant = quant or DEFAULT_QUANT
    withdrawSpellscrolls()
    if spellscrolls() >= quant then
        print("Legion Fealty 1: already holding " .. spellscrolls() .. " (target " .. quant .. ")")
        return true
    end
    if not prepare() then return false end
    print("Legion Fealty 1: farming to " .. quant .. " (holding " .. spellscrolls() .. ")")
    while spellscrolls() < quant do
        if not turnInSpellscroll() then return false end
        print("Legion Fealty 1: " .. spellscrolls() .. "/" .. quant)
    end
    print("Legion Fealty 1: " .. spellscrolls() .. "/" .. quant .. " reached")
    return true
end

M.main = M.revenantSpellscroll

if IS_MAIN then
    M.main()
end

return M
