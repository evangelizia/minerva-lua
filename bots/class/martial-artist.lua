--- name: Martial Artist Class
--- keywords: martial artist, class, haku village, hakuvillage, dojo, soul hunter, early game
--- select[Rank up to 10]: Yes, No

-- Martial Artist class acquire, ported from
-- Other/Classes/MartialArtist.cs (GetMartialArtist) in
-- refs/skua-scripts: level 65, the Master's dojo chain in
-- hakuvillage, then buy the class (shop 2490) and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Martial
-- Artist Class, Martial Artist Shop, The Master's Quests,
-- Death's Quests): the class is 0 AC, the Master's quests
-- require level 65 and can only be completed once, and the
-- shop only opens after Cheater Cheater (9928).

-- The chain after 500 Punches and 500 Kicks (9923, a real
-- 500 kills of each beast) demands up to 5,999,500 defeated
-- counts per beast, so Skua cheats it through Death: Soul
-- Hunter (9902 free, 9911 member) takes 10 soul fragments of
-- each boss per turn-in and pays 250,000 (500,000 member) of
-- every defeated item, so hunting 400 (200 member) fragments
-- of each boss buys 40 (20) turn-ins and 10,000,000 defeated
-- of each -- exactly what Deathly Slow Start (9933, 500,000),
-- Discount Diploma (9924, 500,000), One Million Miles
-- Searching (9925, 1,000,000), Ughhhhhh (9926, 2,000,000) and
-- Work Smarter, Not Harder (9927, 5,999,500) consume between
-- them. The stacking is skipped when the defeated counts
-- already cover 9933 or 9927 is already chain-complete, so a
-- rerun resuming after the stack does not farm another
-- 400 fragments.

-- Creel sits in towerofdoom5's locked boss cell: on the host
-- a generic hunt transfer there is refused, so the fragment
-- hunt plays the Tower of Doom story to floor 5 and walks to
-- the boss cell the way DragonOfTime hunts its tower bosses
-- (bots.story.tower-of-doom). The UpdateQuest(9607) Skua
-- sends before the Zakhvatchik hunt is kept as a best-effort
-- chain move. Skua's EquipClass(Solo) before the boss hunts
-- is Class.useSet("solo") here, which keeps the current class
-- when the set is unset. The C# GoldFarm helper is never
-- called by GetMartialArtist and is not ported.

-- Reused instead of reimplemented: the leveling farm
-- (bots/farm/leveling), one-quest runner (lib/class), the
-- Tower of Doom story, the merge buy (lib/shared), and the
-- class rank-up farm (bots/farm/rank-up-class).
--
-- M.getMartialArtist(opts) is exported for scripts that need
-- the class; opts.rankUp (default true) ranks it to 10 after
-- buying, and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Class = require("lib.class")
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local RankUp = require("bots.farm.rank-up-class")
local TowerOfDoom = require("bots.story.tower-of-doom")

local LABEL = "Martial Artist"
local SHOP = 2490
local SHOP_MAP = "hakuvillage"
local REQUIRED_LEVEL = 65
local SOUL_QUEST_FREE = 9902
local SOUL_QUEST_MEMBER = 9911
local SOUL_UPDATE_QUEST = 9607
local CREEL_FLOOR = 5
local CREEL_ITEM = "Creel's Soul Fragment"
local DEFEATED_ITEMS = {
    "Frogzard Defeated",
    "Gorillaphant Defeated",
    "Dragon Defeated",
}
local DEFEATED_IDS = { 88660, 88661, 88662 }
local FIRST_BIG_QTY = 500000

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(LABEL)
end

-- A synced lib predating Class.useSet has no swap to make; skip it there.
local function useSet(role)
    if Class.useSet then return Class.useSet(role) end
end

local function chainDone(questId)
    local q = bot.quest(questId)
    local known = q.ensureKnown()
    if not known then return false end
    return Shared.chainCompleted(q)
end

local function stackingDone()
    if chainDone(9927) then return true end
    for _, item in ipairs(DEFEATED_ITEMS) do
        if bot.inventory.count(item) < FIRST_BIG_QTY then return false end
    end
    return true
end

local function huntCreel(qty)
    if bot.inventory.count(CREEL_ITEM) >= qty then return true end
    local progressed, progressErr = TowerOfDoom.towerProgress(CREEL_FLOOR)
    if not progressed then return false, progressErr end
    bot.drop.add(CREEL_ITEM)
    local stalls, lastCount = 0, bot.inventory.count(CREEL_ITEM)
    local bossCell
    while bot.inventory.count(CREEL_ITEM) < qty do
        if bossCell == nil or bot.cell() ~= bossCell then
            local walked, cellOrErr = TowerOfDoom.walkToBoss(CREEL_FLOOR)
            if not walked then return false, cellOrErr end
            bossCell = cellOrErr
        end
        bot.checkpoint()
        local monster = bot.monster("Creel")
        if monster then
            local result = bot.kill(monster, { timeout = 600000 })
            bot.drop.pickup({ CREEL_ITEM })
            local nowCount = bot.inventory.count(CREEL_ITEM)
            if nowCount > lastCount then
                lastCount = nowCount
                stalls = 0
            elseif result == "killed" then
                stalls = stalls + 1
                if stalls >= 200 then
                    bot.checkpoint(nil)
                    return false, "no progress after " .. stalls
                        .. " kills hunting " .. CREEL_ITEM
                end
            end
        else
            bot.wait(500)
        end
    end
    bot.checkpoint(nil)
    return true
end

-- Death's Soul Hunter stack: hunt a full multi turn-in of
-- soul fragments from the three bosses, then turn in as many
-- times as the fragments cover. The defeated rewards are
-- permanent items (88660-88662) registered at the top of the
-- acquire, so a reward landing on the floor is claimed.
local function stackSoulHunter()
    local member = engine.player.upgraded and true or false
    local questId = member and SOUL_QUEST_MEMBER or SOUL_QUEST_FREE
    local fragQty = member and 200 or 400

    useSet("solo")

    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. questId .. " did not load: " .. tostring(why)
    end
    local accepted, acceptErr = Shared.acceptQuest(questId)
    if not accepted then
        return false, "quest " .. questId .. " did not accept: "
            .. tostring(acceptErr)
    end
    if accepted.isAccepted and not accepted.isAccepted() then
        return false, "quest " .. questId
            .. " accept did not stick (not accepted server-side)"
    end

    local hunted, huntErr = Shared.huntItem("dreadfight", {
        monster = "SUPER Dreadhaven General",
        item = "Dreadhaven General's Soul Fragment", qty = fragQty,
    }, { quest = q, timeout = false })
    if not hunted then return false, huntErr end

    local _, moveErr = Shared.updateChain(SOUL_UPDATE_QUEST)
    if moveErr then print(LABEL .. ": " .. tostring(moveErr)) end

    hunted, huntErr = Shared.huntItem("hakuwar", {
        monster = "Zakhvatchik",
        item = "Zakhvatchik's Soul Fragment", qty = fragQty,
    }, { quest = q, timeout = false })
    if not hunted then return false, huntErr end

    local creelOk, creelErr = huntCreel(fragQty)
    if not creelOk then return false, creelErr end

    local times = q.maxTurnIns()
    if not times or times < 1 then
        return false, "quest " .. questId .. " has no turn-ins ready"
    end
    local turned, turnErr = Shared.turnIn(q, { times = times })
    if not turned then
        return false, "quest " .. questId .. " turn-in failed: "
            .. tostring(turnErr)
    end
    print(LABEL .. ": Soul Hunter turned in " .. times .. "x")
    return true
end

function M.getMartialArtist(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print(LABEL .. ": already owned")
        if rankUp and not RankUp.rankUpClass(LABEL, { label = LABEL }) then
            return false, LABEL .. " owned but rank 10 not reached"
        end
        return true
    end

    bot.drop.add(LABEL)
    for _, itemId in ipairs(DEFEATED_IDS) do
        bot.drop.add(itemId)
    end

    if (bot.player.level or 0) < REQUIRED_LEVEL then
        if not Leveling.main(REQUIRED_LEVEL) then
            return false, "level " .. REQUIRED_LEVEL .. " not reached"
        end
    end

    -- 9922 | Join My Dojo
    local ok, err = Class.runQuest(9922, {})
    if not ok then return false, err end

    -- 9923 | 500 Punches and 500 Kicks: the one honest grind.
    ok, err = Class.runQuest(9923, {
        { map = "nexus", monster = "Frogzard",
          item = "Frogzard Defeated", qty = 500 },
        { map = "arcangrove", monster = "Gorillaphant",
          item = "Gorillaphant Defeated", qty = 500 },
        { map = "etherwardes", monster = "Water Dragon Warrior",
          item = "Dragon Defeated", qty = 500 },
    })
    if not ok then return false, err end

    if not stackingDone() then
        local stacked, stackErr = stackSoulHunter()
        if not stacked then return false, stackErr end
    end

    -- 9933 Deathly Slow Start, then 9924-9927: the stacked
    -- defeated counts turn in here, each quest in chain order.
    for _, questId in ipairs({ 9933, 9924, 9925, 9926, 9927 }) do
        ok, err = Class.runQuest(questId, {})
        if not ok then return false, err end
    end

    -- 9928 | Cheater Cheater: the shop gate.
    ok, err = Class.runQuest(9928, {
        { map = "hakuvillage", monster = "The Master",
          item = "The Master Fought", qty = 1 },
    })
    if not ok then return false, err end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, LABEL, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print(LABEL .. ": acquired")

    if rankUp and not RankUp.rankUpClass(LABEL, { label = LABEL }) then
        return false, LABEL .. " acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getMartialArtist

function M.main()
    local ok, err = M.getMartialArtist({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
