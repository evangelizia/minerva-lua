--- name: Head of the Legion Beast
--- keywords: head of the legion beast, lotlb, legion beast, helm, penance, indulgence, seven circles, sevencircleswar, beast soul, souls of heresy, essence of wrath, badge
--- select[Farm badge]: No, Yes

-- Head of the Legion Beast, ported from
-- Legion/HeadOfTheLegionBeast.cs: run the Seven Circles War story
-- (bots/story/legion/seven-circles-war), farm the six Circle Helms
-- into Helms of the Seven Circles, Penance x30 and Indulgence x30,
-- Legion Tokens to 15000 (bots/farm/legion/legion-token) and Beast Soul
-- x15 off The Beast in sevencircleswar r17, then buy the head at
-- shop 1984. Merge costs cross-checked against the wiki (Head of
-- the Legion Beast page). The optional badge step turns in quest
-- 8082 after buying, Skua's Farm Badge option.
--
-- Penance merges at shop 1984 (1x each Essence of Wrath/Violence/
-- Treachery + 15 Souls of Heresy per unit, souls stack-capped at
-- 300, so at most 20 Penance are crafted per souls batch). Those
-- resources are turn-in rewards of the repeatable sevencircleswar
-- quests, not monster drops: 7979/7985/7988 pay the three essences
-- on their guard kills, while 7983 (plus the 7980/7981 medal quests
-- on the same Heresy Guard kills) pays Souls of Heresy.
-- Indulgence cycles quest 7978 in sevencircles (Souls of Limbo
-- from Limbo Guards, essences off Luxuria, Gluttony and Avarice).
-- M.penance and M.indulgence are exported at absolute quantities
-- for the forge cape chain (Avarice needs 50 of each).
--
-- Not ported, matching the other ports: Skua's class swaps and
-- GearStore saves, including its ArchPaladin preference for The
-- Beast hunts. Fights use the equipped class, so bring a
-- solo-capable class for The Beast. The banking blacklist is not
-- ported either; this script never banks these items.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")
local LegionToken = require("bots.farm.legion.legion-token")
local SevenCirclesWar = require("bots.story.legion.seven-circles-war")

local LABEL = "HeadOfTheLegionBeast"
local HEAD = "Head of the Legion Beast"
local WAR_SHOP = 1984
local WAR_MAP = "sevencircleswar"
local CIRCLES_SHOP = 1980
local CIRCLES_MAP = "sevencircles"
local SOULS_MAX_STACK = 300
local SOULS_PER_PENANCE = 15

-- Every item this script farms or buys, picked up off the floor
-- as it lands (Skua's banking blacklist list).
local HEAD_ITEMS = {
    "Penance", "Essence of Wrath", "Essence of Violence",
    "Essence of Treachery", "Souls of Heresy", "Indulgence",
    "Beast Soul", "Helms of the Seven Circles", "Faces of Violence",
    "Crown of Wrath", "Stare of Greed", "Gluttony's Maw",
    "Aspect of Luxuria", "Face of Treachery", "Souls of Limbo",
    "Essence of Luxuria", "Essence of Gluttony", "Essence of Avarice",
}

local function count(item)
    return bot.inventory.count(item)
end

local function unlocked(id)
    return bot.quest(id).isUnlocked()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id)
    if not q then
        print(LABEL .. ": quest " .. id .. " did not accept: " .. tostring(err))
        return nil, err
    end
    return q
end

local function buyItem(shopId, map, item, quant)
    Shared.withdrawBank(item)
    local have = bot.inventory.count(item) + bot.inventory.count(item, "house")
    if have >= quant then return true end
    local missing = quant - have
    local before = bot.inventory.count(item)
    local called, bought, err = pcall(function()
        return bot.shop(shopId, map):buy(item, missing)
    end)
    if not called then
        return false, item .. ": shop " .. shopId .. " failed: " .. tostring(bought)
    end
    if not bought then
        return false, item .. ": " .. tostring(err)
    end
    if not Shared.waitFor(item, before + missing, { timeout = 5000 }) then
        return false, item .. " did not arrive after buying it"
    end
    return true
end

local function farmLegionTokens(quant)
    if count("Legion Token") >= quant then return true end
    print(LABEL .. ": farming Legion Token to " .. quant)
    if not LegionToken.main(quant) then
        print(LABEL .. ": Legion Token " .. quant .. " not reached")
        return false
    end
    return true
end

-- Accepts every quest in the list that is not already active.
local function acceptAll(quests)
    local accepted = 0
    for _, q in ipairs(quests) do
        if q.isAccepted() then
            accepted = accepted + 1
        else
            local ok, err = q.accept()
            if ok then
                accepted = accepted + 1
            elseif err then
                print(LABEL .. ": quest " .. q.id .. " did not accept: "
                    .. tostring(err))
            end
        end
    end
    return accepted
end

-- Turns in every accepted quest whose turn-in items are held.
local function turnInReady(quests)
    local turned = 0
    for _, q in ipairs(quests) do
        if q.isAccepted() and q.isReady() then
            local ok, err = Shared.turnIn(q, { register_rewards = true })
            if not ok then
                return nil, "quest " .. q.id .. " turn-in failed: "
                    .. tostring(err)
            end
            turned = turned + 1
        end
    end
    return turned
end

-- The war quests pay the resource on turn-in, not as a monster drop:
-- accept them, kill the guard that drops their turn-in items, turn in
-- whatever is ready and accept again until the resource reaches quant.
local function farmQuestRewards(questIds, cell, pad, monster, item, quant,
    opts)
    opts = opts or {}
    quant = quant or 1
    if count(item) >= quant then return true end
    local quests = {}
    for _, id in ipairs(questIds) do
        local q = bot.quest(id)
        local known, why = q.ensureKnown()
        if not known then
            return false, "quest " .. id .. " did not load: " .. tostring(why)
        end
        if not q.isUnlocked() then
            return false, "quest " .. id .. " is not unlocked"
        end
        quests[#quests + 1] = q
    end
    if bot.travel(WAR_MAP, cell, pad) == false then
        return false, "could not reach " .. WAR_MAP .. " " .. cell
    end
    bot.checkpoint()
    local tracked = { item }
    for _, q in ipairs(quests) do
        for _, need in ipairs((q.data() and q.data().turnin) or {}) do
            tracked[#tracked + 1] = need.item
        end
    end
    bot.drop.add(tracked)
    local query
    if monster then
        local wanted = monster:lower()
        query = function(_, row)
            return row and row.name and row.name:lower() == wanted
        end
    else
        query = function() return true end
    end
    print(LABEL .. ": farming " .. item .. " to " .. quant
        .. " (holding " .. count(item) .. ")")
    local stallKills = 0
    local stallLimit = opts.maxStallKills or 300
    while count(item) < quant do
        if acceptAll(quests) == 0 then
            bot.checkpoint(nil)
            return false, "no quest for " .. item .. " could be accepted"
        end
        local turned, turnErr = turnInReady(quests)
        if turned == nil then
            bot.checkpoint(nil)
            return false, turnErr
        end
        if count(item) >= quant then break end
        if turned > 0 then
            stallKills = 0
            print(LABEL .. ": " .. item .. " " .. count(item) .. "/" .. quant)
        elseif bot.monster(query) then
            local result = bot.kill(query, { timeout = 120000 })
            if result == "killed" then
                bot.drop.pickup(tracked)
                stallKills = stallKills + 1
                if stallKills >= stallLimit then
                    bot.checkpoint(nil)
                    return false, item .. " made no progress after "
                        .. stallKills .. " kills"
                end
            else
                bot.wait(250)
            end
        else
            bot.wait(250)
        end
        local now = bot.cell()
        if now and now:lower() ~= cell:lower() then
            if bot.travel(WAR_MAP, cell, pad) == false then
                bot.checkpoint(nil)
                return false, "could not return to " .. cell
            end
            bot.checkpoint()
        end
    end
    bot.checkpoint(nil)
    print(LABEL .. ": " .. item .. " " .. count(item) .. "/" .. quant
        .. " reached")
    return true
end

function M.essenceWrath(quant)
    return farmQuestRewards({ 7979 }, "Enter", "Spawn", "Wrath Guard",
        "Essence of Wrath", quant or 300)
end

function M.essenceViolence(quant)
    return farmQuestRewards({ 7985 }, "r9", "Left", "Violence Guard",
        "Essence of Violence", quant or 300)
end

function M.essenceTreachery(quant)
    -- Treachery stacks to 50 (the other essences stack to 300).
    quant = math.min(quant or 300, 50)
    return farmQuestRewards({ 7988 }, "r13", "Left", "Treachery Guard",
        "Essence of Treachery", quant)
end

function M.soulsHeresy(quant)
    quant = math.min(quant or SOULS_MAX_STACK, SOULS_MAX_STACK)
    if count("Souls of Heresy") >= quant then return true end
    if not unlocked(7983) then
        SevenCirclesWar.main()
    end
    -- 7980/7981 medal turn-ins ride along on the same Heresy Guard
    -- kills; a refusal there does not block the souls themselves.
    return farmQuestRewards({ 7983, 7980, 7981 }, "r7", "Left",
        "Heresy Guard", "Souls of Heresy", quant)
end

-- Craft Penance at shop 1984 in batches: merge whatever the held
-- essences and souls allow, otherwise farm the missing materials
-- for the next batch (at most 20 Penance per 300-soul stack).
function M.penance(quant)
    quant = quant or 300
    print(LABEL .. ": farming Penance to " .. quant
        .. " (holding " .. count("Penance") .. ")")
    while count("Penance") < quant do
        local remaining = quant - count("Penance")
        local craftable = math.min(remaining,
            count("Essence of Wrath"), count("Essence of Violence"),
            count("Essence of Treachery"),
            count("Souls of Heresy") // SOULS_PER_PENANCE)
        if craftable > 0 then
            local before = count("Penance")
            local called, bought, err = pcall(function()
                return bot.shop(WAR_SHOP, WAR_MAP):buy("Penance", craftable)
            end)
            if not called then
                print(LABEL .. ": Penance buy failed: " .. tostring(bought))
                return false, tostring(bought)
            end
            if not bought then
                print(LABEL .. ": Penance buy refused: " .. tostring(err))
                return false, err
            end
            if not Shared.waitFor("Penance", before + craftable,
                { timeout = 5000 }) then
                print(LABEL .. ": Penance did not arrive after merging it")
                return false, "Penance did not arrive"
            end
            print(LABEL .. ": Penance " .. count("Penance") .. "/" .. quant)
        else
            local batch = math.min(remaining,
                SOULS_MAX_STACK // SOULS_PER_PENANCE)
            local ok, err
            ok, err = M.essenceWrath(batch)
            if not ok then return false, err end
            ok, err = M.essenceViolence(batch)
            if not ok then return false, err end
            ok, err = M.essenceTreachery(batch)
            if not ok then return false, err end
            local soulsTarget = batch * SOULS_PER_PENANCE
            if count("Souls of Heresy") < soulsTarget then
                ok, err = M.soulsHeresy(soulsTarget)
                if not ok then return false, err end
            end
        end
    end
    print(LABEL .. ": Penance " .. count("Penance") .. "/" .. quant .. " reached")
    return true
end

-- Indulgence cycles quest 7978: Souls of Limbo x25 plus one each
-- of the Luxuria, Gluttony and Avarice essences per turn-in,
-- batched up to three turn-ins at a time like Skua. Hunt targets are
-- absolute (batch x need), not count-plus-need: these are temp items
-- stack-capped at 75 souls and 3 per essence, so a relative target
-- past the cap can never be reached and the count freezes there.
function M.indulgence(quant)
    quant = quant or 100
    print(LABEL .. ": farming Indulgence to " .. quant
        .. " (holding " .. count("Indulgence") .. ")")
    bot.drop.add({ "Souls of Limbo", "Essence of Luxuria",
        "Essence of Gluttony", "Essence of Avarice", "Indulgence" })
    while count("Indulgence") < quant do
        local batch = math.min(quant - count("Indulgence"), 3)
        local q, acceptErr = accept(7978)
        if not q then return false, acceptErr end
        local soulsTarget = batch * 25
        local ok, huntErr = Shared.huntInCell(CIRCLES_MAP, "r2", "Left",
            "Limbo Guard", "Souls of Limbo", soulsTarget,
            { timeout = false, quest = q })
        if not ok then
            print(LABEL .. ": Souls of Limbo hunt failed: " .. tostring(huntErr))
            return false, huntErr
        end
        local bosses = {
            { cell = "r4", monster = "Luxuria", item = "Essence of Luxuria" },
            { cell = "r6", monster = "Gluttony", item = "Essence of Gluttony" },
            { cell = "r8", monster = "Avarice", item = "Essence of Avarice" },
        }
        for _, boss in ipairs(bosses) do
            local target = batch
            local hunted, err2 = Shared.huntInCell(CIRCLES_MAP, boss.cell,
                "Left", boss.monster, boss.item, target, { timeout = false })
            if not hunted then
                print(LABEL .. ": " .. boss.item .. " hunt failed: "
                    .. tostring(err2))
                return false, err2
            end
        end
        local turned, turnErr = Shared.turnIn(q, {
            times = batch, register_rewards = true })
        if not turned then
            print(LABEL .. ": quest 7978 turn-in failed: " .. tostring(turnErr))
            return false, turnErr
        end
        q.waitChain()
        print(LABEL .. ": Indulgence " .. count("Indulgence")
            .. "/" .. quant)
    end
    return true
end

function M.circleHelm(helm, war)
    if bot.inventory.owns(helm) then
        print(LABEL .. ": " .. helm .. " already owned")
        return true
    end
    print(LABEL .. ": farming " .. helm)
    if not farmLegionTokens(1500) then return false end
    local ok, err
    if war then
        ok, err = M.penance(10)
        if not ok then return false, err end
        ok, err = buyItem(WAR_SHOP, WAR_MAP, helm, 1)
    else
        ok, err = M.indulgence(10)
        if not ok then return false, err end
        ok, err = buyItem(CIRCLES_SHOP, CIRCLES_MAP, helm, 1)
    end
    if not ok then
        print(LABEL .. ": " .. helm .. " buy failed: " .. tostring(err))
        return false, err
    end
    print(LABEL .. ": " .. helm .. " acquired")
    return true
end

function M.helmSevenCircles()
    if bot.inventory.owns("Helms of the Seven Circles") then
        print(LABEL .. ": Helms of the Seven Circles already owned")
        return true
    end
    bot.drop.add(HEAD_ITEMS)
    local helms = {
        { name = "Aspect of Luxuria", war = false },
        { name = "Gluttony's Maw", war = false },
        { name = "Stare of Greed", war = false },
        { name = "Crown of Wrath", war = true },
        { name = "Face of Treachery", war = true },
        { name = "Faces of Violence", war = true },
    }
    for _, helm in ipairs(helms) do
        local ok, err = M.circleHelm(helm.name, helm.war)
        if not ok then return false, err end
    end
    local bought, buyErr = buyItem(WAR_SHOP, WAR_MAP,
        "Helms of the Seven Circles", 1)
    if not bought then
        print(LABEL .. ": Helms of the Seven Circles buy failed: "
            .. tostring(buyErr))
        return false, buyErr
    end
    return true
end

local function badgeQuest()
    print(LABEL .. ": turning in the badge quest 8082")
    Shared.withdrawBank(HEAD)
    local q, acceptErr = accept(8082)
    if not q then return false, acceptErr end
    -- Solo boss hunt, not Shared.huntInCell: that hunt only ends once
    -- every party member also holds the drop, but members cannot accept
    -- 8082 without owning the head helm themselves (and may never land
    -- a Beast Slain), so the host would kill The Beast forever and
    -- never reach the turn-in. Skua's badge step hunts solo too.
    if bot.travel(WAR_MAP, "r17", "Left") == false then
        return false, "could not join " .. WAR_MAP
    end
    bot.checkpoint()
    bot.drop.add("Beast Slain")
    while count("Beast Slain") < 1 do
        if not q.isAccepted() then
            bot.checkpoint(nil)
            -- A death cutscene can finish the quest itself; the
            -- turn-in below then reads as already completed.
            if q.status() == "completed" then break end
            return false, "quest 8082 is no longer accepted, so"
                .. " Beast Slain cannot drop"
        end
        if bot.monster("The Beast") then
            local result = bot.kill("The Beast", { timeout = 600000 })
            bot.drop.pickup({ "Beast Slain" })
            if result ~= "killed" then bot.wait(500) end
        else
            bot.wait(500)
        end
        local cell = bot.cell()
        if not cell or cell:lower() ~= "r17" then
            bot.travel(WAR_MAP, "r17", "Left")
            bot.checkpoint()
        end
    end
    bot.checkpoint(nil)
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        print(LABEL .. ": quest 8082 turn-in failed: " .. tostring(turnErr))
        return false, turnErr
    end
    return true
end

function M.main(badge)
    local wantBadge = badge
    if wantBadge == nil then
        wantBadge = MINERVA.inputs["Farm badge"] == "Yes"
    end
    if bot.inventory.owns(HEAD) then
        if not wantBadge then
            print(LABEL .. ": already owned")
            return true
        end
        local ok, err = badgeQuest()
        if not ok then
            print(LABEL .. ": badge quest failed: " .. tostring(err))
            return false
        end
        return true
    end

    SevenCirclesWar.main()
    bot.drop.add(HEAD_ITEMS)

    local ok, err = M.helmSevenCircles()
    if not ok then return false end
    ok, err = M.penance(30)
    if not ok then return false end
    ok, err = M.indulgence(30)
    if not ok then return false end
    if not farmLegionTokens(15000) then return false end

    print(LABEL .. ": farming Beast Soul to 15 (holding "
        .. count("Beast Soul") .. ")")
    local hunted, huntErr = Shared.huntInCell(WAR_MAP, "r17", "Left",
        "The Beast", "Beast Soul", 15, { timeout = false })
    if not hunted then
        print(LABEL .. ": Beast Soul hunt failed: " .. tostring(huntErr))
        return false
    end

    local bought, buyErr = buyItem(WAR_SHOP, WAR_MAP, HEAD, 1)
    if not bought then
        print(LABEL .. ": " .. HEAD .. " buy failed: " .. tostring(buyErr))
        return false
    end
    print(LABEL .. ": acquired")

    if wantBadge then
        local badgeOk, badgeErr = badgeQuest()
        if not badgeOk then
            print(LABEL .. ": badge quest failed: " .. tostring(badgeErr))
            return false
        end
    end
    return true
end

M.getHeadOfTheLegionBeast = M.main

if IS_MAIN then
    M.main()
end

return M
