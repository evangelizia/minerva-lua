--- name: Legion Fealty 4
--- keywords: legion, revenant, fealty, legion revenant, class, lr, full

-- Legion Fealty 4 (quest 6900): the Legion Revenant class unlock, ported from
-- CoreLR.GetLR. Completes Legion Fealty 1-3 once when needed, farms 20
-- Revenant's Spellscrolls, 6 Conquest Wreaths and 10 Exalted Crowns, then turns
-- quest 6900 in and waits for the class. Fights with whichever class is
-- equipped; Skua's class rank-up is not ported.

local IS_MAIN = bot.isMain()

local M = {}
local QUEST = 6900
local CLASS = "Legion Revenant"
local ARMOR = "Legion Revenant Armor"
local CROWN = "Exalted Crown"
local SPELLSCROLL = "Revenant's Spellscroll"
local WREATH = "Conquest Wreath"
local SPELLSCROLL_QTY = 20
local WREATH_QTY = 6
local CROWN_QTY = 10

local JoinLegion = require("bots.join-legion")
local Fealty1 = require("bots.class.legion-revenant.legion-fealty-1")
local Fealty2 = require("bots.class.legion-revenant.legion-fealty-2")
local Fealty3 = require("bots.class.legion-revenant.legion-fealty-3")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function farmMaterials()
    if not Fealty1.completeOnce() then
        print("Legion Fealty 4: Legion Fealty 1 did not complete")
        return false
    end
    if not Fealty1.revenantSpellscroll(SPELLSCROLL_QTY) then
        print("Legion Fealty 4: could not farm " .. SPELLSCROLL)
        return false
    end
    if not Fealty2.completeOnce() then
        print("Legion Fealty 4: Legion Fealty 2 did not complete")
        return false
    end
    if not Fealty2.conquestWreath(WREATH_QTY) then
        print("Legion Fealty 4: could not farm " .. WREATH)
        return false
    end
    if not Fealty3.completeOnce() then
        print("Legion Fealty 4: Legion Fealty 3 did not complete")
        return false
    end
    if not Fealty3.exaltedCrown(CROWN_QTY) then
        print("Legion Fealty 4: could not farm " .. CROWN)
        return false
    end
    return true
end

local function runQuestOnce()
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        print("Legion Fealty 4: quest " .. QUEST .. " did not load: " .. tostring(why))
        return false
    end
    local accepted, acceptErr = q.accept()
    if not accepted then
        print("Legion Fealty 4: quest " .. QUEST .. " did not accept: " .. tostring(acceptErr))
        return false
    end
    local turned, turnErr = q.turnIn()
    if not turned then
        print("Legion Fealty 4: quest " .. QUEST .. " turn-in failed: " .. tostring(turnErr))
        return false
    end
    return true
end

local function waitForClass()
    local spent = 0
    while not bot.inventory.owns(CLASS) and spent < 20000 do
        bot.drop.pickup({ CLASS, ARMOR, CROWN })
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS) then
        print("Legion Fealty 4: " .. CLASS .. " did not arrive after the turn-in")
        return false
    end
    local waited = 0
    while not completedBefore(QUEST) and waited < 3000 do
        waited = waited + bot.wait(100)
    end
    if not completedBefore(QUEST) then
        print("Legion Fealty 4: quest " .. QUEST .. " did not mark as completed")
        return false
    end
    return true
end

function M.unlock()
    if completedBefore(QUEST) then
        print("Legion Fealty 4: already completed, " .. CLASS .. " unlocked")
        return true
    end
    if not JoinLegion.join() then
        print("Legion Fealty 4: join the Legion first (see above), then run this again")
        return false
    end
    bot.drop.add({ CROWN, CLASS, ARMOR })
    if not farmMaterials() then return false end
    print("Legion Fealty 4: turning in quest " .. QUEST)
    if not runQuestOnce() then return false end
    if not waitForClass() then return false end
    print("Legion Fealty 4: " .. CLASS .. " unlocked")
    return true
end

M.main = M.unlock

if IS_MAIN then
    M.main()
end

return M
