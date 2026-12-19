--- name: King's Echo Class
--- keywords: king's echo, kings echo, kingsecho, ke, class, alteon, cold thunder, termina temple

-- King's Echo class unlock, ported from Other/Classes/KingsEcho.cs (GetKE).
-- Level 80, the 13 Lords of Chaos, Good and Swordhaven rank 10, then
-- Alden's Liberation Armor through the Bocklin Treasury merge. For Echo of
-- the King (10439) it runs Age of Ruin through Cold Thunder (9851), farms
-- the crown, sword and reforged armor the chain accepts
-- with (quests 10440-10442), buys Alden's Mace, turns in Familial Blessing
-- (10438) and the chain quest, then buys the class (item 95742) from shop
-- 2630 in terminatemple.
--
-- Reused instead of reimplemented: leveling (bots/farm/leveling), the rep
-- farms (bots/rep/good, bots/rep/swordhaven), the Treasury merge
-- (bots/farm/merges/bocklin-treasury), Gold Vouchers for quest 10441
-- (lib/gold-voucher), the 13 Lords of Chaos runner
-- (bots/story/chaos-lords/00-chaos-lords, prologue included), and Age of
-- Ruin through Cold Thunder. Skua's Complete13LOC(true) extras (the
-- Khasaanda troll side and the falcontower Extra chain) are not run; the
-- gates this class needs are the Alteon slot for 10442, Swordhaven rank
-- 10, and Alden's Liberation Armor as 10441's accept requirement.
--
-- Not ported, matching the other class ports: Skua's EquipClass choices
-- and boosts (fights use the equipped class, so bring a solo-capable class
-- for the bosses), its gold handling (quest 10441 needs 100 Gold Voucher
-- 500k, 50M gold must already be held), and the final class rank-up.

local IS_MAIN = bot.isMain()

local M = {}

local CLASS = "King's Echo"
local CLASS_ITEM = 95742
local MACE_ITEM = 96387

local AgeOfRuin = require("bots.story.age-of-ruin.00-age-of-ruin")
local ChaosLords = require("bots.story.chaos-lords.00-chaos-lords")
local Good = require("bots.rep.good")
local Leveling = require("bots.farm.leveling")
local Shared = require("lib.shared")
local Swordhaven = require("bots.rep.swordhaven")
local Treasury = require("bots.farm.merges.bocklin-treasury")
local Voucher = require("lib.gold-voucher")

local chainCompleted = Shared.chainCompleted

-- The saga runner raises on a failed chapter.
local function complete13LoC()
    local ok, err = pcall(function() return ChaosLords.main() end)
    if not ok then
        print("King's Echo: 13 Lords of Chaos did not complete: " .. tostring(err))
        return false
    end
    return err ~= false
end

-- Runs one quest: accept, then its steps in order (hunts with an optional
-- map/cell/pad, collects, or a `run` function), then turn it in. Hunts
-- never time out: these chains are long with low-rate drops, and a
-- timed-out hunt would abandon the quest mid-way.
local function runQuest(id, steps, opts)
    opts = opts or {}
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. id .. " did not load: " .. tostring(why)
    end
    -- force skips the chain-completed shortcut for quests whose slot
    -- value is shared with an earlier chain quest (10442 shares slot
    -- 131 value 28 with the saga finale, so completing 13LoC alone
    -- reads as 10442 done even though the sword was never farmed).
    if not opts.force and chainCompleted(q) then
        print("King's Echo: quest " .. id .. " is already completed")
        return true
    end
    local accepted, acceptErr = Shared.acceptQuest(id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. id .. " did not accept: " .. tostring(acceptErr)
        end
        return true
    end
    q = accepted
    -- An accept whose reply reads fine but never sticks server-side
    -- (refs checks IsInProgress here) would hunt forever for a temp
    -- item that can only drop under the accepted quest: fail loud.
    if q.isAccepted and not q.isAccepted() then
        return false, "quest " .. id .. " accept did not stick (not accepted server-side)"
    end
    for _, step in ipairs(steps or {}) do
        local ok, err
        if step.run then
            ok, err = step.run()
        elseif step.collect then
            ok, err = Shared.collectMapItems(step.map, step.collect)
        else
            ok, err = Shared.huntItem(step.map, step, { timeout = false, quest = q })
        end
        if not ok then
            return false, "quest " .. id .. " " .. tostring(err or "step failed")
        end
    end
    local turned, turnErr = Shared.turnIn(q,
        { choice = q.rewardChoice(), register_rewards = true })
    if not turned then
        return false, "quest " .. id .. " turn-in failed: " .. tostring(turnErr)
    end
    local data = q.data()
    if data and data.slot and data.slot > 0 and not chainCompleted(q) then
        if not q.waitChain() then
            return false, "quest " .. id .. " did not advance its chain slot"
        end
    end
    return true
end

local function buyItemById(shopId, map, itemId, name)
    if bot.inventory.owns(itemId) then return true end
    local before = bot.inventory.count(itemId)
    local called, bought, err = pcall(function()
        return bot.shop(shopId, map):buyId(itemId)
    end)
    if not called then
        return false, "shop " .. shopId .. " failed: " .. tostring(bought)
    end
    if not bought then
        return false, "could not buy " .. name .. ": " .. tostring(err)
    end
    if not Shared.waitFor(itemId, before + 1, { timeout = 5000 }) then
        return false, name .. " did not arrive after buying it"
    end
    return true
end

-- Skua sends UpdateQuest(8361) before Purify The Crown so the Queen of
-- Monsters hunt unlocks. Only move the chain slot forward.
local function updateChain8361()
    local q = bot.quest(8361)
    local known, why = q.ensureKnown()
    if not known then
        print("King's Echo: quest 8361 did not load: " .. tostring(why))
        return false
    end
    local data = q.data()
    if not data or not data.slot or not data.value then
        print("King's Echo: quest 8361 has no chain slot")
        return false
    end
    if bot.questValue(data.slot) >= data.value then return true end
    engine.send("updateQuest", data.slot, data.value)
    if not q.waitChain(3000) then
        print("King's Echo: quest 8361 chain value did not update")
    end
    return true
end

local function ensureCrown()
    if bot.inventory.owns("King Alteon's Crown") then return true end
    if not chainCompleted(bot.quest(8361)) then
        if not updateChain8361() then return false, "quest 8361 chain did not update" end
    end
    return runQuest(10440, {
        { map = "transformation", monster = "Queen of Monsters", item = "Calcified Tear", qty = 60 },
        { map = "dreadhaven", monster = "Slugwrath", item = "Whispers of Chaos", qty = 40 },
        { map = "ultradrakath", monster = "Champion of Chaos", item = "Trace of Chaos", qty = 13 },
    })
end

local function ensureSword()
    if bot.inventory.owns("Royal Dragon Sword") then return true end
    bot.drop.add({
        "Endured Against Chaos", "Endured Against a Fallen Friend",
        "Endured Against the Great Dragon", "Endured Against the Defiler",
        "Endured Against the Monster King",
    })
    local defiler
    if engine.player.upgraded then
        defiler = { map = "shattersword", monster = "Graveclaw the Defiler",
            item = "Endured Against the Defiler", qty = 100 }
    else
        defiler = { map = "infernalarena", monster = "Destructive Defiler",
            item = "Endured Against the Defiler", qty = 100 }
    end
    return runQuest(10442, {
        { map = "chaoswar", cell = "r9", pad = "Left",
            item = "Endured Against Chaos", qty = 113 },
        { map = "falcontower", monster = "Sepulchure", item = "Endured Against a Fallen Friend", qty = 100 },
        { map = "naoisegrave", monster = "Volgritian", item = "Endured Against the Great Dragon", qty = 70 },
        defiler,
        { map = "ebondungeon", monster = "Dethrix", item = "Endured Against the Monster King", qty = 90 },
    }, { force = true })
end

local function buyVouchers()
    local ok, err = Voucher.buy("500k", 100)
    if not ok then return false, err end
    local _, bankErr = Shared.withdrawBank("Gold Voucher 500k")
    if bankErr then return false, bankErr end
    return true
end

local function ensureReforgedArmor()
    if bot.inventory.owns("Alteon's Reforged Armor") then return true end
    return runQuest(10441, {
        { run = buyVouchers },
        { map = "thelimacity", cell = "r5", pad = "Center", item = "Dwarven Gold", qty = 30 },
        { map = "liatarahill", cell = "r9", pad = "Left", item = "Skye Gold", qty = 50 },
        { map = "atlaskingdom", cell = "r2", pad = "Left", item = "Atlas Gold", qty = 75 },
        { map = "camlan", cell = "r9", pad = "Left", item = "Camlan Gold", qty = 120 },
    })
end

local function throughColdThunder()
    -- No Shadows of War prerequisite: Familiar Faces (9213) is slot 508
    -- value 1 with no accept requirements, the Age of Ruin chain advances
    -- on its own slots, and Sea Voice preps Vigil from shop 2320 itself.
    -- Skua's TerminaTemple Mana Cradle call is saga-order baggage here.
    local ok, err = pcall(function() return AgeOfRuin.main({ through = 16 }) end)
    if not ok then
        print("King's Echo: Age of Ruin through Cold Thunder did not complete: "
            .. tostring(err))
        return false
    end
    return err ~= false
end

local function stop(ok, err)
    if not ok then
        print("King's Echo: " .. tostring(err or "stage failed"))
        print("King's Echo: not acquired")
    end
    return ok
end

function M.main()
    if bot.inventory.owns(CLASS) then
        print("King's Echo: already owned")
        return true
    end
    if not stop(Leveling.main(80)) then return false end
    if not stop(complete13LoC(), "13 Lords of Chaos did not complete") then return false end
    if not stop(Good.main(), "Good reputation did not reach rank 10") then return false end
    if not stop(Swordhaven.main(), "Swordhaven reputation did not reach rank 10") then return false end
    if not stop(Treasury.buy("Alden's Liberation Armor"),
        "Alden's Liberation Armor was not bought") then return false end

    if not chainCompleted(bot.quest(10439)) then
        if not stop(throughColdThunder(), "Age of Ruin did not complete") then return false end
        if not stop(ensureCrown()) then return false end
        if not stop(ensureSword()) then return false end
        if not stop(ensureReforgedArmor()) then return false end
        if not stop(buyItemById(2631, "castle", MACE_ITEM, "Alden's Mace")) then return false end
        if not stop(runQuest(10438, {
            { map = "terminatemple", collect = {
                { send = 15048, item = "Talk to Tara", qty = 1 },
            } },
        })) then return false end
        if not stop(runQuest(10439, {})) then return false end
        if not stop(buyItemById(2630, "terminatemple", CLASS_ITEM, CLASS)) then return false end
    end
    print("King's Echo: acquired")
    return true
end

M.getKE = M.main

if IS_MAIN then
    M.main()
end

return M
