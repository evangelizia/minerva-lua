--- name: Legion Fealty 3
--- keywords: legion, revenant, fealty, exalted crown, class, lr

-- Legion Fealty 3 (quest 6899): the Exalted Crown farm, ported from
-- CoreLR.ExaltedCrown. Completes Legion Fealty 2 once when needed, joins the
-- Legion, finishes the Seraphic War questline, then turns the quest in until
-- the bag holds 10 crowns, the amount Legion Fealty 4 asks for. Each turn-in
-- needs a Hooded Legion Cowl, 4000 Legion Tokens, 300 Dage's Favor, an Emblem
-- of Dage, 30 Diamond Tokens of Dage and 100 Dark Tokens. Fights with whichever
-- class is equipped.

local IS_MAIN = bot.isMain()

local M = {}
local DEFAULT_QUANT = 10
local QUEST = 6899
local CROWN = "Exalted Crown"
local COWL = "Hooded Legion Cowl"
local ROUND4 = "Legion Round 4 Medal"
local EMBLEM = "Emblem of Dage"
local DIAMOND = "Diamond Token of Dage"
local DARK = "Dark Token"

local JoinLegion = require("bots.join-legion")
local Fealty2 = require("bots.class.legion-revenant.legion-fealty-2")
local SeraphicWar = require("bots.story.legion.seraphic-war")
local LegionToken = require("bots.farm.legion.legion-token")
local Shared = require("lib.shared")

local MEDALS = {
    "Legion Round 1 Medal",
    "Legion Round 2 Medal",
    "Legion Round 3 Medal",
    ROUND4,
}

local MEDAL_QUESTS = {
    { id = 4738, hunts = {
        { item = "Nation Rookie Defeated", qty = 5, map = "shadowblast",
            monster = "Caesaristhedark" },
        { item = "Shadowscythe Rookie Defeated", qty = 5, map = "shadowblast",
            monster = "Shadowrise Guard" },
    } },
    { id = 4739, hunts = {
        { item = "Nation Veteran Defeated", qty = 7, map = "shadowblast",
            monster = "Carnage" },
        { item = "Shadowscythe Veteran Defeated", qty = 7, map = "shadowblast",
            monster = "Doombringer" },
    } },
    { id = 4740, hunts = {
        { item = "Nation Elite Defeated", qty = 10, map = "shadowblast",
            monster = "Minotaurofwar" },
        { item = "Shadowscythe Elite Defeated", qty = 10, map = "shadowblast",
            monster = "Draconic Doomknight" },
    } },
    { id = 4741, hunts = {
        { item = "Thanatos Vanquished", qty = 1, map = "shadowblast",
            monster = "Thanatos" },
    } },
}

local EMBLEM_HUNTS = {
    { item = "Gem of Mastery", qty = 1, map = "shadowblast", monster = "Carnage" },
    { item = "Legion Seal", qty = 25, map = "shadowblast", cell = "r10", pad = "Left" },
}

local DIAMOND_HUNTS = {
    { item = "Defeated Makai", qty = 25, map = "tercessuinotlim", cell = "m2",
        pad = "Left" },
    { item = "Carnax Eye", qty = 1, map = "aqlesson", cell = "Frame9", pad = "Right",
        monster = "Carnax" },
    { item = "Kathool Tentacle", qty = 1, map = "deepchaos", monster = "Kathool" },
    { item = "Red Dragon's Fang", qty = 1, map = "lair", monster = "Red Dragon" },
    { item = "Blood Titan's Blade", qty = 1, map = "bloodtitan",
        monster = "Blood Titan" },
    { item = "Fluffy's Bones", qty = 1, map = "dflesson", cell = "r12", pad = "Right",
        monster = "Fluffy the Dracolich" },
}

local DARK_QUESTS = {
    { id = 6248, item = "Seraphic Medals", qty = 5 },
    { id = 6249, item = "Mega Seraphic Medals", qty = 3 },
    { id = 6251, item = "Seraphic Commanders Slain", qty = 6 },
}

local function crowns()
    return bot.inventory.count(CROWN)
end

local function withdrawCrowns()
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(CROWN, "bank")
    if stored > 0 then
        print("Legion Fealty 3: withdrawing " .. stored .. " from the bank")
        Shared.withdrawBank(CROWN)
    end
end

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function acceptQuest(id)
    local q, err = Shared.acceptQuest(id)
    if not q then
        print("Legion Fealty 3: quest " .. id .. " did not accept: " .. tostring(err))
    end
    return q
end

local function huntReq(req)
    local ok, err = Shared.huntWithCheckpoint(req, { timeout = false })
    if not ok then
        print("Legion Fealty 3: hunt " .. tostring(req.item) .. " failed: " .. tostring(err))
    end
    return ok
end

local function runHuntQuest(id, hunts)
    local q = acceptQuest(id)
    if not q then return false end
    for _, req in ipairs(hunts) do
        if not huntReq(req) then return false end
    end
    local turned, err = q.turnIn()
    if not turned then
        print("Legion Fealty 3: quest " .. id .. " turn-in failed: " .. tostring(err))
        return false
    end
    return true
end

local function prepare()
    if not Fealty2.completeOnce() then
        print("Legion Fealty 3: Legion Fealty 2 did not complete, cannot unlock quest "
            .. QUEST)
        return false
    end
    if not JoinLegion.join() then
        print("Legion Fealty 3: join the Legion first (see above), then run this again")
        return false
    end
    if not SeraphicWar.questline() then
        print("Legion Fealty 3: Seraphic War did not complete")
        return false
    end
    bot.drop.add({ CROWN, COWL, "Legion Token", "Dage's Favor", EMBLEM, DIAMOND, DARK })
    return true
end

local function ensureCowl()
    if Shared.ensureBag(COWL, 1) then return true end
    local ok, err = bot.shop(216, "underworld"):buy(COWL)
    if not ok then
        print("Legion Fealty 3: could not buy " .. COWL .. ": " .. tostring(err))
        return false
    end
    if not Shared.waitFor(COWL, 1, { timeout = 5000 }) then
        print("Legion Fealty 3: " .. COWL .. " did not arrive after buying it")
        return false
    end
    return true
end

local function dageFavor(quant)
    if Shared.ensureBag("Dage's Favor", quant) then return true end
    bot.drop.add({ "Dage's Approval", "Dage's Favor" })
    return huntReq({ item = "Dage's Favor", qty = quant, map = "underworld",
        cell = "r16", pad = "Left" })
end

local function legionRound4Medal()
    if bot.inventory.owns(ROUND4) then return true end
    print("Legion Fealty 3: acquiring the Legion Round 4 Medal")
    bot.drop.add(MEDALS)
    local owned = 0
    for i = #MEDALS - 1, 1, -1 do
        if Shared.ensureBag(MEDALS[i], 1) then
            owned = i
            break
        end
    end
    for i = owned + 1, #MEDALS do
        local step = MEDAL_QUESTS[i]
        local before = bot.inventory.count(MEDALS[i])
        if not runHuntQuest(step.id, step.hunts) then return false end
        if not Shared.waitFor(MEDALS[i], before + 1, { timeout = 5000 }) then
            print("Legion Fealty 3: " .. MEDALS[i] .. " did not arrive after the turn-in")
            return false
        end
        print("Legion Fealty 3: " .. MEDALS[i] .. " acquired")
    end
    return true
end

local function emblemOfDage(quant)
    if Shared.ensureBag(EMBLEM, quant) then return true end
    if not Shared.ensureBag(ROUND4, 1) and not legionRound4Medal() then return false end
    bot.drop.add({ "Legion Seal", "Gem of Mastery", EMBLEM })
    print("Legion Fealty 3: farming Emblem of Dage to " .. quant)
    while bot.inventory.count(EMBLEM) < quant do
        local before = bot.inventory.count(EMBLEM)
        if not runHuntQuest(4742, EMBLEM_HUNTS) then return false end
        if not Shared.waitFor(EMBLEM, before + 1, { timeout = 5000 }) then
            print("Legion Fealty 3: Emblem of Dage did not arrive after the turn-in")
            return false
        end
    end
    return true
end

local function diamondTokenOfDage(quant)
    if Shared.ensureBag(DIAMOND, quant) then return true end
    if not Shared.ensureBag(ROUND4, 1) and not legionRound4Medal() then return false end
    if bot.inventory.count("Legion Token") < 50 and not LegionToken.main(50) then
        print("Legion Fealty 3: Legion Token farm did not reach 50 for quest 4743")
        return false
    end
    bot.drop.add({ DIAMOND, "Legion Token" })
    print("Legion Fealty 3: farming Diamond Token of Dage to " .. quant)
    while bot.inventory.count(DIAMOND) < quant do
        local before = bot.inventory.count(DIAMOND)
        if not runHuntQuest(4743, DIAMOND_HUNTS) then return false end
        if not Shared.waitFor(DIAMOND, before + 1, { timeout = 5000 }) then
            print("Legion Fealty 3: Diamond Token of Dage did not arrive after the turn-in")
            return false
        end
    end
    return true
end

local function darkToken(quant)
    if Shared.ensureBag(DARK, quant) then return true end
    bot.drop.add({ DARK, "Seraphic Medals", "Mega Seraphic Medals",
        "Seraphic Commanders Slain" })
    print("Legion Fealty 3: farming Dark Token to " .. quant)
    -- Quests are accepted lazily, one round at a time: 6251
    -- (slot 266 value 10) is still locked when the farm starts
    -- (the Seraphic War story ends at slot 8) and only opens
    -- after 6248/6249 turn in once, so a quest that will not
    -- accept yet is skipped this round, not fatal.
    while bot.inventory.count(DARK) < quant do
        local before = bot.inventory.count(DARK)
        local anyAccepted = false
        for _, entry in ipairs(DARK_QUESTS) do
            if bot.inventory.count(DARK) >= quant then break end
            local q = acceptQuest(entry.id)
            if not q then
                print("Legion Fealty 3: quest " .. entry.id
                    .. " not accepted yet, skipping this round")
            else
                anyAccepted = true
                if not huntReq({ item = entry.item, qty = entry.qty, map = "seraphicwardage",
                    cell = "r3", pad = "Left" }) then
                    return false
                end
                if q.status() == "accepted" then
                    local turned, err = q.turnIn()
                    if not turned then
                        print("Legion Fealty 3: quest " .. entry.id
                            .. " turn-in failed: " .. tostring(err))
                        return false
                    end
                    acceptQuest(entry.id)
                end
            end
        end
        if not anyAccepted then
            print("Legion Fealty 3: no Dark Token quest could be accepted")
            return false
        end
        if not Shared.waitFor(DARK, before + 1, { timeout = 5000 }) then
            print("Legion Fealty 3: Dark Token did not arrive after the turn-ins")
            return false
        end
        print("Legion Fealty 3: Dark Token " .. bot.inventory.count(DARK) .. "/" .. quant)
    end
    return true
end

-- Accepting 6899 the way Legion Fealty 4 accepts 6900: stand
-- in seraphicwar first so the host client's quest tree has the
-- quest loaded, and when the client-side unlock check still
-- refuses (its chain slot 307 lags the server's after a
-- turn-in, which otherwise stops the crown loop after the
-- first completion), ask the server directly.
local function acceptFealty3()
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        print("Legion Fealty 3: quest " .. QUEST .. " did not load: "
            .. tostring(why))
        return nil
    end
    bot.travel("seraphicwar")
    local accepted, acceptErr = q.accept()
    if not accepted and tostring(acceptErr):find("not unlocked", 1, true) then
        local slots = engine.questSlots()
        print("Legion Fealty 3: client slot 307 is "
            .. tostring(bot.questValue(307)) .. ", server slot is "
            .. tostring(slots and slots[307]) .. "; accepting directly")
        engine.send("acceptQuest", QUEST)
        local spent = 0
        while not q.isAccepted() and spent < 5000 do
            spent = spent + bot.wait(250)
        end
        accepted = q.isAccepted()
        if not accepted then acceptErr = "server refused a direct accept" end
    end
    if not accepted then
        print("Legion Fealty 3: quest " .. QUEST .. " did not accept: "
            .. tostring(acceptErr))
        return nil
    end
    return q
end

local function runQuestOnce()
    local q = acceptFealty3()
    if not q then return false end
    if not ensureCowl() then return false end
    if not LegionToken.main(4000) then
        print("Legion Fealty 3: Legion Token farm did not reach 4000")
        return false
    end
    if not dageFavor(300) then return false end
    if not emblemOfDage(1) then return false end
    if not diamondTokenOfDage(30) then return false end
    if not darkToken(100) then return false end
    local before = crowns()
    local turned, err = q.turnIn()
    if not turned then
        print("Legion Fealty 3: quest " .. QUEST .. " turn-in failed: " .. tostring(err))
        return false
    end
    return true, before
end

local function turnInCrown()
    local ran, before = runQuestOnce()
    if not ran then return false end
    if not Shared.waitFor(CROWN, before + 1, { timeout = 5000 }) then
        print("Legion Fealty 3: Exalted Crown did not arrive after the turn-in")
        return false
    end
    return true
end

M.darkToken = darkToken

function M.completeOnce()
    if completedBefore(QUEST) then return true end
    if not prepare() then return false end
    print("Legion Fealty 3: completing quest " .. QUEST .. " once")
    if not runQuestOnce() then return false end
    local spent = 0
    while not completedBefore(QUEST) and spent < 3000 do
        spent = spent + bot.wait(100)
    end
    if not completedBefore(QUEST) then
        print("Legion Fealty 3: quest " .. QUEST .. " did not mark as completed")
        return false
    end
    return true
end

function M.exaltedCrown(quant, opts)
    quant = quant or DEFAULT_QUANT
    withdrawCrowns()
    if crowns() >= quant then
        print("Legion Fealty 3: already holding " .. crowns() .. " (target " .. quant .. ")")
        return true
    end
    if not prepare() then return false end
    print("Legion Fealty 3: farming to " .. quant .. " (holding " .. crowns() .. ")")
    while crowns() < quant do
        if not turnInCrown() then return false end
        print("Legion Fealty 3: " .. crowns() .. "/" .. quant)
    end
    print("Legion Fealty 3: " .. crowns() .. "/" .. quant .. " reached")
    return true
end

M.main = M.exaltedCrown

if IS_MAIN then
    M.main()
end

return M
