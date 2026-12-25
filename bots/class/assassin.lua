--- name: Assassin Class
--- keywords: assassin, ninja, class, mazumi, greenguardwest, hit job
--- select[Rank up to 10]: Yes, No

-- Assassin class unlock, ported from Story/Mazumi.cs (MazumiQuests) in
-- refs/skua-scripts, the chain Skua's Fresh-Account Joe kit runs before
-- buying a dodge class: quests 90-92 on shared slot 10, then buy from
-- Mazumi's shops in greenguardwest. Cross-checked against the wiki
-- (tools/aqw-wiki: Mazumi's Quests, Assassin Shop, Ninja, Breken the
-- Vile, Ogug Stoneaxe) and live shop loads on the client (shop 27
-- "Assassin", item 434; shop 178 "Mazumi's Shop", Ninja item 87633).
--
-- Assassin, Ninja Warrior and Ninja are the same skills; the
-- difference is the Legendary rank 10 passive on the first two.
-- Assassin is the member shop item, so an account without an upgraded
-- membership buys Ninja (shop 178) instead, the way the Joe kit does.
-- Owning any of the three counts as done.
--
-- Reused instead of reimplemented: leveling to 25
-- (bots/farm/leveling; Skua farms 25 before the chain because Hit
-- Job's bosses are level 18 with 9-11k HP), the quest hunts
-- (Shared.completeQuest), the shop buys (Shared.buyAndWait), and the
-- class rank-up farm (bots/farm/rank-up-class). Skua's
-- EquipClass(Solo) for Hit Job is not ported, as in the other class
-- ports: fights use the equipped class.
--
-- M.getAssassin(opts) is exported for scripts that need the class;
-- opts.rankUp (default true) ranks the acquired copy to 10, and also
-- ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local RankUp = require("bots.farm.rank-up-class")

local MAP = "greenguardwest"
local PIRATE_MAP = "pirates"
local ASSASSIN_SHOP = 27
local NINJA_SHOP = 178
local LEVEL_TARGET = 25

local QUEST_STEPS = {
    { id = 90, map = PIRATE_MAP, steps = {
        { item = "Pirate Medallion", qty = 12, monster = "Fishman Soldier" },
    } },
    { id = 91, map = MAP, steps = {
        { item = "Kittarian's Wallet", qty = 2, monster = "Kittarian" },
        { item = "River Fishman's Wallet", qty = 2, monster = "River Fishman" },
        { item = "Slime-Soaked Wallet", qty = 2, monster = "Slime" },
        -- West1 holds an extra frogzard that is not part of the hunt.
        { kill = { item = "Frogzard's Lint Hoard", qty = 2,
            monster = "Frogzard", cell = "West3", pad = "Up" } },
        { kill = { item = "Big Bad Boar's Wallet", qty = 1,
            monster = "Big Bad Boar", cell = "West12", pad = "Up" } },
    } },
    { id = 92, map = MAP, steps = {
        { item = "Breken the Vile's Sword", qty = 1, monster = "Breken the Vile" },
        { item = "Ogug Stoneaxe's Helmet", qty = 1, monster = "Ogug Stoneaxe" },
    } },
}

local chainCompleted = Shared.chainCompleted

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ownedClass()
    for _, name in ipairs({ "Assassin", "Ninja Warrior", "Ninja" }) do
        if bot.inventory.owns(name) then return name end
    end
    return nil
end

local function completeStep(step)
    local q = bot.quest(step.id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. step.id .. " did not load: " .. tostring(why)
    end
    if chainCompleted(q) then
        print("Assassin: quest " .. step.id .. " is already completed")
        return true
    end
    local ok, err = Shared.completeQuest(step.id, step.map, step.steps,
        { wait_chain = true, temp = true })
    if not ok then return false, err end
    if not chainCompleted(q) then
        if not q.waitChain() then
            return false, "quest " .. step.id .. " did not advance its chain slot"
        end
    end
    return true
end

function M.getAssassin(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    local owned = ownedClass()
    if owned then
        print("Assassin: " .. owned .. " already owned")
        if rankUp and not RankUp.rankUpClass(owned, { label = owned }) then
            return false, owned .. " owned but rank 10 not reached"
        end
        return true
    end

    if (bot.player.level or 0) < LEVEL_TARGET then
        print("Assassin: leveling to " .. LEVEL_TARGET .. " for the Hit Job bosses")
        if not Leveling.main(LEVEL_TARGET) then
            return false, "level " .. LEVEL_TARGET .. " not reached"
        end
    end

    for _, step in ipairs(QUEST_STEPS) do
        local ok, err = completeStep(step)
        if not ok then
            return false, "quest " .. step.id .. " failed: " .. tostring(err)
        end
    end
    if not chainCompleted(bot.quest(92)) then
        return false, "Hit Job did not complete"
    end

    print("Assassin: prerequisites complete, buying the class")
    local acquired
    if engine.player.upgraded then
        local bought, buyErr = Shared.buyAndWait(ASSASSIN_SHOP, MAP, "Assassin", 1)
        if bought then
            acquired = "Assassin"
        else
            print("Assassin: shop buy failed (" .. tostring(buyErr)
                .. "), falling back to Ninja")
        end
    end
    if not acquired then
        local bought, buyErr = Shared.buyAndWait(NINJA_SHOP, MAP, "Ninja", 1)
        if not bought then
            return false, "could not buy Ninja: " .. tostring(buyErr)
        end
        acquired = "Ninja"
    end
    print("Assassin: acquired " .. acquired)

    if rankUp and not RankUp.rankUpClass(acquired, { label = acquired }) then
        return false, acquired .. " acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getAssassin

function M.main()
    local ok, err = M.getAssassin({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Assassin: " .. tostring(err))
        print("Assassin: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
