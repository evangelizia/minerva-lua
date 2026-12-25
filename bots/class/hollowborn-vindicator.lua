--- name: Hollowborn Vindicator Class
--- keywords: hollowborn vindicator, hbv, class, condensed grace, gramiel, weekly, insignia, hollowborn, vindicator badge, vindicator crest, grace orb, trial of the vessel
--- select[Insignia weekly]: No, Yes
--- select[Rank up to 10]: Yes, No
--- select[Pre-farm all weeks]: No, Yes

-- Hollowborn Vindicator class acquire, ported from
-- Hollowborn/HollowbornVindicator(NonInsignia).cs and
-- HollowbornVindicator(Insignia).cs in refs/skua-scripts. Both
-- buy the merge class (item 94357) from shop 2593 in
-- ultragramielhub for 4 Condensed Grace, and Condensed Grace
-- only comes from a weekly turn-in, one per week, so the class
-- takes at least four weekly runs. Cross-checked against the
-- wiki (tools/aqw-wiki: Hollowborn Vindicator, merge row 4x
-- Condensed Grace) and Skua's QuestData.json for the weekly
-- requirements and rewards below.
--
-- The two weekly paths share slot 578 at value 11, which the
-- Dawn Sanctum finale (9986) opens. "Trial of the Vessel"
-- (10299, the default) takes the big mats: 1500 Hollow Souls,
-- 400 Grace Orbs, 300 Gramiel's Emblems, 200 Vindicator Badges,
-- 100 Vindicator Crests and 1 Death's Power per turn-in.
-- "Echoes of a Forgotten Fate" (10300, Insignia weekly) takes
-- about a twentieth of the mats (75/20/15/10/5/1) but also
-- consumes 5 Gramiel the Graceful's Insignias per turn-in; the
-- insignias themselves come from the weekly Ultra Gramiel kill
-- (10301), which this script does not run, as in Skua: it only
-- requires 5 held. Weekly availability reads the raw quest
-- status, not isCompleted: turning 10299/10300 in sets slot 578
-- to their own value, so the chain check would read done for
-- every week after the first.
--
-- Material farms, ported from Hollowborn/Materials/*.cs in
-- refs/skua-scripts: Death's Power off Death in shadowattack
-- (10299 accepted first, as the drop needs it), Hollow Souls
-- anywhere in shadowrealm r9, Gramiel's Emblems off Celestial
-- Gramiel in dawnsanctum, and Vindicator Badges, Grace Orbs and
-- Vindicator Crests by repeating their turn-in quests
-- (8299/10296, 9291/10297, 9865/10298; the legend versions pay
-- double). Those three are repeatable slot 420 quests the story
-- has already passed, so their loops force the run: the chain
-- check reads them completed forever.
--
-- Prereqs, as in Skua: level 80 (bots/farm/leveling), Hollowborn
-- rank 10 (bots/rep/hollowborn) and the Dawn Sanctum story
-- (bots/story/hollowborn/06-dawn-sanctum). Reused instead of
-- reimplemented: leveling, the rep farm, the story chapter, the
-- first-week material specs the dawn-fortress and shadowrealm
-- merges already teach (lib/merge ingredient lists), the class
-- rank-up farm (bots/farm/rank-up-class) and the merge buy
-- (lib/shared). Skua's EquipClass swaps are not ported, as in
-- the other class ports. "Pre-farm all weeks" banks every
-- missing week's mats in the first run; off (the port default,
-- Skua defaults it on) each weekly run farms only its own week.
--
-- M.getHollowbornVindicator(opts) is exported for scripts that
-- need the class; opts.rankUp (default true) ranks it to 10
-- after buying and also ranks an owned copy, opts.insignia
-- picks the 10300 weekly, and opts.preFarm banks all missing
-- weeks of mats. A run that cannot finish today answers false
-- with the Condensed Grace progress, so callers stop for the
-- week instead of failing.

local IS_MAIN = bot.isMain()

local M = {}
local ClassLib = require("lib.class")
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local RankUp = require("bots.farm.rank-up-class")
local HollowbornRep = require("bots.rep.hollowborn")
local DawnSanctum = require("bots.story.hollowborn.06-dawn-sanctum")

local CLASS = "Hollowborn Vindicator"
local CLASS_ITEM = 94357
local SHOP = 2593
local SHOP_MAP = "ultragramielhub"
local GRACE = "Condensed Grace"
local GRACE_QTY = 4
local WEEKLY = 10299
local WEEKLY_INSIGNIA = 10300
local INSIGNIA = "Gramiel the Graceful's Insignia"
local INSIGNIA_ITEM = 94336

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function totalCount(item)
    bot.inventory.ensureBank()
    return bot.inventory.count(item)
        + bot.inventory.count(item, "bank")
        + bot.inventory.count(item, "house")
end

-- True when the weekly reads spent, from its raw status and any
-- refusal wording, never the chain check (see the header).
local function weeklyDone(q, err)
    if q.status() == "completed" then return true end
    if not err then return false end
    local text = tostring(err):lower()
    return text:find("already completed", 1, true) ~= nil
        or text:find("today", 1, true) ~= nil
        or text:find("this week", 1, true) ~= nil
        or text:find("tomorrow", 1, true) ~= nil
        or text:find("next week", 1, true) ~= nil
        or text:find("once a week", 1, true) ~= nil
        or text:find("weekly", 1, true) ~= nil
end

-- Death's Power only drops while 10299 is accepted server-side,
-- so accept it before the hunt and ignore a refusal here (the
-- weekly turn-in below reports a genuinely unavailable weekly).
-- The hunt runs in bursts with a no-progress stop: Death is a solo
-- boss and this hunt fights with the equipped class, so a class
-- that cannot kill Death otherwise dies, walks back and dies again
-- forever on an unbounded hunt without ever banking a material.
local function farmDeathPower(qty)
    bot.quest(WEEKLY).accept()
    bot.drop.add("Death's Power")
    local have = bot.inventory.count("Death's Power")
    local dryBursts = 0
    while have < qty do
        local ok, err = Shared.huntInCell("shadowattack", "Boss", "Left",
            "Death", "Death's Power", qty, { timeout = 120000 })
        local now = bot.inventory.count("Death's Power")
        if now > have then
            have = now
            dryBursts = 0
        else
            dryBursts = dryBursts + 1
            if dryBursts >= 3 then
                return false, "Death's Power hunt made no progress in "
                    .. (dryBursts * 2) .. " minutes off Death "
                    .. "(equip a solo-capable class for Death)"
            end
            if not ok and tostring(err):sub(1, 14) ~= "hunt timed out" then
                return false, err
            end
        end
    end
    return true
end

local function farmHollowSouls(qty)
    return Shared.huntInCell("shadowrealm", "r9", "Left", nil,
        "Hollow Soul", qty, { timeout = false })
end

local function farmEmblems(qty)
    return Shared.huntItem("dawnsanctum", {
        monster = "Celestial Gramiel", item = "Gramiel's Emblem",
        qty = qty,
    }, { timeout = false })
end

-- One forced cycle of a repeatable material quest. The cycle
-- answers false and why on failure; a quest that reads done by
-- chain value alone can swallow a failed hunt inside runQuest,
-- so callers verify the reward count actually rose.
local function runCycle(questId, steps, rewardItem)
    bot.drop.add(rewardItem)
    return ClassLib.runQuest(questId, steps,
        { skipCompleted = false, waitChain = false })
end

local function cycleUntil(item, qty, questId, steps, label)
    local stalls = 0
    while totalCount(item) < qty do
        local before = totalCount(item)
        local ok, err = runCycle(questId, steps, item)
        if not ok then
            return false, label .. " cycle (quest " .. questId
                .. ") failed: " .. tostring(err)
        end
        if totalCount(item) <= before then
            stalls = stalls + 1
            if stalls >= 3 then
                return false, label .. " quest " .. questId
                    .. " stopped paying " .. item
            end
        else
            stalls = 0
        end
    end
    return true
end

local function farmBadges(qty)
    local questId = engine.player.upgraded and 10296 or 8299
    return cycleUntil("Vindicator Badge", qty, questId, {
        { map = "trygve", cell = "r3", pad = "Left",
            monster = "Blood Eagle", item = "Eagle Heart", qty = 8 },
        { map = "trygve", cell = "r4", pad = "Left",
            monster = "Rune Boar", item = "Boar Heart", qty = 8 },
        { map = "trygve", monster = "Gramiel",
            item = "Vindicator Seal", qty = 1 },
    }, "Vindicator Badge")
end

local function farmOrbs(qty)
    local questId = engine.player.upgraded and 10297 or 9291
    return cycleUntil("Grace Orb", qty, questId, {
        { map = "neofortress", monster = "Vindicator Recruit",
            item = "Grace Extracted", qty = 20 },
    }, "Grace Orb")
end

local function farmCrests(qty)
    local questId = engine.player.upgraded and 10298 or 9865
    return cycleUntil("Vindicator Crest", qty, questId, {
        { map = "neotower", monster = "Vindicator Assassin",
            item = "Vindicated Blades", qty = 1 },
        { map = "neotower", monster = "Vindicator BeastTamer",
            item = "Vindicated Chain", qty = 1 },
        { map = "neotower", monster = "Vindicator Priest",
            item = "Vindicated Scripture", qty = 1 },
    }, "Vindicator Crest")
end

-- Farm knobs by item id, the way the weekly's turn-in rows and
-- the merge ingredient lists key them.
local MATERIAL_FARMS = {
    [47830] = farmDeathPower,
    [55159] = farmHollowSouls,
    [63978] = farmBadges,
    [78531] = farmOrbs,
    [87396] = farmEmblems,
    [87925] = farmCrests,
}

-- Farms `weeks` worth of every material the weekly turn-in
-- needs, reading the amounts off the quest definition. Items
-- already held across bag, bank and house count first; the
-- insignia itself is a gate, not a farm, and is skipped here.
local function farmWeeklyMats(q, weeks)
    local data = q.data()
    for _, need in ipairs((data and data.turnin) or {}) do
        if need.item ~= INSIGNIA_ITEM then
            local qty = (need.qty or 1) * weeks
            if not Shared.ensureBag(need.item, qty) then
                local farm = MATERIAL_FARMS[need.item]
                if not farm then
                    return false, "no farm taught for weekly material "
                        .. tostring(need.item)
                end
                local ok, err = farm(qty)
                if not ok then
                    return false, "weekly material hunt failed: "
                        .. tostring(err)
                end
            end
        end
    end
    return true
end

local function progress(grace)
    return "only " .. grace .. "/" .. GRACE_QTY .. " Condensed Grace; "
        .. "weekly done for this week, run again next week"
end

function M.getHollowbornVindicator(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false
    local insignia = opts.insignia == true
    local preFarm = opts.preFarm == true
    local weeklyId = insignia and WEEKLY_INSIGNIA or WEEKLY
    local label = "HollowbornVindicator"

    if bot.inventory.owns(CLASS_ITEM) then
        print(label .. ": already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = label }) then
            return false, "Hollowborn Vindicator owned but rank 10 not reached"
        end
        return true
    end

    if (bot.player.level or 0) < 80 then
        if not Leveling.main(80) then
            return false, "level 80 not reached"
        end
    end
    if not HollowbornRep.main() then
        return false, "Hollowborn reputation rank 10 not reached"
    end
    if not DawnSanctum.main() then
        return false, "Dawn Sanctum story not complete"
    end

    local grace = totalCount(GRACE)
    if grace < GRACE_QTY then
        if insignia and totalCount(INSIGNIA) < 5 then
            return false, "requires 5x " .. INSIGNIA .. " held"
        end
        local q = bot.quest(weeklyId)
        local known, why = q.ensureKnown()
        if not known then
            return false, "weekly quest " .. weeklyId
                .. " did not load: " .. tostring(why)
        end
        local done = q.status() == "completed"
        if not done then
            local accepted, err = q.accept()
            if not accepted then
                if weeklyDone(q, err) then
                    done = true
                else
                    return false, "weekly quest " .. weeklyId
                        .. " did not accept: " .. tostring(err)
                end
            end
        end
        if done then
            -- The turn-in is spent this week. The non-insignia
            -- path still banks future mats when pre-farming, as
            -- Skua does; the insignia path stops before farming.
            if preFarm and not insignia then
                local ok, err = farmWeeklyMats(q, GRACE_QTY - grace)
                if not ok then return false, err end
            end
            return false, progress(grace)
        end
        local weeks = preFarm and (GRACE_QTY - grace) or 1
        local farmed, farmErr = farmWeeklyMats(q, weeks)
        if not farmed then return false, farmErr end
        -- Turn-in items must sit in the bag, banked mats included.
        local data = q.data()
        for _, need in ipairs((data and data.turnin) or {}) do
            local held, heldErr = Shared.ensureBag(need.item, need.qty or 1)
            if not held then
                return false, "weekly turn-in items not in the bag: "
                    .. tostring(heldErr)
            end
        end
        print(label .. ": turning in weekly quest " .. weeklyId)
        bot.drop.add(GRACE)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "weekly quest " .. weeklyId
                .. " turn-in failed: " .. tostring(turnErr)
        end
        grace = totalCount(GRACE)
        if grace < GRACE_QTY then
            return false, progress(grace)
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS_ITEM, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print(label .. ": acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = label }) then
        return false, "Hollowborn Vindicator acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getHollowbornVindicator
M.getHBV = M.getHollowbornVindicator

function M.main()
    local ok, err = M.getHollowbornVindicator({
        insignia = input("Insignia weekly", "No") == "Yes",
        rankUp = input("Rank up to 10", "Yes") == "Yes",
        preFarm = input("Pre-farm all weeks", "No") == "Yes",
    })
    if not ok then
        print("HollowbornVindicator: " .. tostring(err))
        print("HollowbornVindicator: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
