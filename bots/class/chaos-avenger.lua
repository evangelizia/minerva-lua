--- name: Chaos Avenger Class
--- keywords: chaos avenger, cav, class, 13 lords of chaos, champion drakath, fragment of the dragon, fragment of mount doomskull, fragment of the queen, fragments of the lords a, fragments of the lords b, parallel chaos amulet, champion drakath insignia
--- select[Rank up to 10]: Yes, No

-- Chaos Avenger class unlock, ported from
-- Chaos/ChaosAvengerPreReqs.cs (GetClass) in refs/skua-scripts.
-- Finishes the 13 Lords of Chaos saga, farms the quest items for
-- "Chaos Avenger Class" (quest 8301), turns it in and buys the class
-- from shop 2056 in championdrakath. Cross-checked against the wiki
-- (tools/aqw-wiki) and Skua's QuestData.json:
--
--   Fragment of the Dragon x1       Hero (Chaos Lord), chaoslord r2
--   Fragment of Mount Doomskull     Chaorrupted Rogue, mountdoomskull b5
--     x1300
--   Fragments of the Lords A x1     merge at championdrakath shop 2055
--                                     from Escherion's Robe, Vath's
--                                     Chaotic Dragonlord Armor, Chaos
--                                     Shogun Armor, Wolfwing Armor,
--                                     Discordia Armor, Ledgermayne
--   Fragments of the Lords B x1     merge at championdrakath shop 2055
--                                     from Tibicenas, Soul of Chaos Armor,
--                                     Iadoa, Chaos Lionfang Armor, Chaos
--                                     Lord Alteon, Xiang Chaos
--   Fragment of the Queen x13       Queen of Monsters, transformation,
--                                     after chain 8094
--   Parallel Chaos Amulet x1       20 Champion Drakath Insignia at
--                                     championdrakath shop 2055
--
-- The 20 Champion Drakath Insignia are a gate, not a farm, matching
-- Skua (the source description says "besides the insignias"): they come
-- from the weekly quest 8300 (5 per turn-in), run by
-- bots/bosses/champion-drakath.lua. A shortfall stops the script with the
-- count and tells you to run that first.
--
-- Reused instead of reimplemented: the 13 Lords of Chaos saga
-- (bots/story/chaos-lords/00-chaos-lords), leveling
-- (bots/farm/leveling), the class rank-up farm
-- (bots/farm/rank-up-class), the hunt and merge helpers (lib/shared),
-- and the armor hunts used by
-- bots/items/boosted/hollowborn-envoy-of-chaos. Not ported, matching the
-- other ports: Skua's EquipClass swaps, publicRoom hunts and gold
-- boosts. Fights use the equipped class, so bring a solo-capable class
-- for the bosses.
--
-- M.getChaosAvenger(opts) is exported for scripts that need the class;
-- opts.rankUp (default true) ranks it to 10 after buying and also ranks
-- an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local RankUp = require("bots.farm.rank-up-class")
local ChaosLords = require("bots.story.chaos-lords.00-chaos-lords")

local LABEL = "Chaos Avenger"
local CLASS = "Chaos Avenger"
local EMPOWERED_GREATSWORD = "Empowered Chaos Avenger's Greatsword"
local QUEST = 8301
local LEVEL = 80
local SHOP_MAP = "championdrakath"
local SHOP_MERGE = 2055
local SHOP_CLASS = 2056
local INSIGNIA = "Champion Drakath Insignia"
local INSIGNIA_QTY = 20
local DRAGON = "Fragment of the Dragon"
local DOOMSKULL = "Fragment of Mount Doomskull"
local DOOMSKULL_QTY = 1300
local LORDS_A = "Fragments of the Lords A"
local LORDS_B = "Fragments of the Lords B"
local QUEEN = "Fragment of the Queen"
local QUEEN_QTY = 13
local AMULET = "Parallel Chaos Amulet"

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function say(text)
    print(LABEL .. ": " .. text)
end

local function ownsClass()
    return bot.inventory.owns(CLASS)
        or bot.inventory.owns(EMPOWERED_GREATSWORD)
end

local function ensureBag(item, qty)
    local ok, err = Shared.ensureBag(item, qty)
    if not ok then return false, tostring(err) end
    return true
end

local function ensureLordsOfChaos()
    local called, result, callErr = pcall(ChaosLords.main)
    if not called then
        return false, "13 Lords of Chaos story: " .. tostring(result)
    end
    if result == false then
        return false, "13 Lords of Chaos story: " .. tostring(callErr)
    end
    return true
end

local function huntArmor(map, monster, item)
    if ensureBag(item, 1) then return true end
    bot.drop.add(item)
    local ok, err = Shared.huntMonster(map, monster, item, 1,
        { timeout = false })
    if not ok then return false, item .. " hunt failed: " .. tostring(err) end
    if not ensureBag(item, 1) then return false, item .. " did not arrive" end
    return true
end

local function huntVathArmor(item)
    if ensureBag(item, 1) then return true end
    bot.drop.add(item)
    local started = engine.now()
    while not bot.inventory.owns(item) do
        if engine.now() - started >= 600000 then
            return false, item .. " hunt timed out in stalagbite"
        end
        if bot.cell() ~= "r2" then
            local called, arrived = pcall(bot.travel, "stalagbite", "r2", "Left")
            if not called or arrived == false then
                return false, "could not join stalagbite r2"
            end
            bot.checkpoint()
        end
        if bot.monster("Stalagbite") then
            bot.kill("Stalagbite", { timeout = 120000 })
        elseif bot.monster("Vath") then
            bot.kill("Vath", { timeout = 120000 })
            bot.drop.pickup({ item })
        else
            bot.wait(250)
        end
    end
    bot.checkpoint(nil)
    return true
end

local function ensureDragonFragment(q)
    if ensureBag(DRAGON, 1) then return true end
    say(DRAGON)
    local ok, err = Shared.huntInCell("chaoslord", "r2", "Left", nil,
        DRAGON, 1, { timeout = false, quest = q })
    if not ok then return false, DRAGON .. " hunt failed: " .. tostring(err) end
    if not ensureBag(DRAGON, 1) then return false, DRAGON .. " did not arrive" end
    return true
end

local function ensureDoomskullFragment(q)
    if ensureBag(DOOMSKULL, DOOMSKULL_QTY) then return true end
    say(DOOMSKULL .. " x" .. DOOMSKULL_QTY)
    local ok, err = Shared.huntInCell("mountdoomskull", "b5", "Left",
        "Chaorrupted Rogue", DOOMSKULL, DOOMSKULL_QTY,
        { timeout = false, quest = q })
    if not ok then
        return false, DOOMSKULL .. " hunt failed: " .. tostring(err)
    end
    if not ensureBag(DOOMSKULL, DOOMSKULL_QTY) then
        return false, DOOMSKULL .. " did not arrive"
    end
    return true
end

local function ensureLordsA()
    if ensureBag(LORDS_A, 1) then return true end
    say(LORDS_A)
    bot.combat.rules("Escherion", "rules.escherion")
    local ok, err = huntArmor("escherion", "Escherion", "Escherion's Robe")
    if not ok then return false, err end
    ok, err = huntVathArmor("Vath's Chaotic Dragonlord Armor")
    if not ok then return false, err end
    bot.combat.rules("Kitsune", "rules.kitsune")
    ok, err = huntArmor("kitsune", "Kitsune", "Chaos Shogun Armor")
    if not ok then return false, err end
    ok, err = huntArmor("wolfwing", "Wolfwing", "Wolfwing Armor")
    if not ok then return false, err end
    ok, err = huntArmor("palooza", "Discordia", "Discordia Armor")
    if not ok then return false, err end
    pcall(require, "rules.ledgermayne")
    bot.combat.rules("Ledgermayne", "rules.ledgermayne")
    ok, err = huntArmor("ledgermayne", "Ledgermayne", "Ledgermayne")
    if not ok then return false, err end
    local bought, buyErr = Shared.buyAndWait(SHOP_MERGE, SHOP_MAP, LORDS_A, 1)
    if not bought then
        return false, LORDS_A .. " merge failed: " .. tostring(buyErr)
    end
    if not ensureBag(LORDS_A, 1) then return false, LORDS_A .. " did not arrive" end
    return true
end

local function ensureLordsB()
    if ensureBag(LORDS_B, 1) then return true end
    say(LORDS_B)
    local ok, err = huntArmor("djinn", "Tibicenas", "Tibicenas")
    if not ok then return false, err end
    ok, err = huntArmor("dreamnexus", "Khasaanda", "Soul of Chaos Armor")
    if not ok then return false, err end
    ok, err = huntArmor("mqlesson", "Dragonoid", "Dragonoid of Hours")
    if not ok then return false, err end
    ok, err = huntArmor("timespace", "Chaos Lord Iadoa", "Iadoa")
    if not ok then return false, err end
    local updated, updateErr = Shared.updateChain(2814)
    if not updated then
        return false, "Lionfang chain: " .. tostring(updateErr)
    end
    if updateErr then say(updateErr) end
    ok, err = huntArmor("stormtemple", "Chaos Lord Lionfang",
        "Chaos Lionfang Armor")
    if not ok then return false, err end
    ok, err = huntArmor("swordhavenfalls", "Chaos Lord Alteon",
        "Chaos Lord Alteon")
    if not ok then return false, err end
    ok, err = Shared.huntInCell("mirrorportal", "r4", "Right",
        "Chaos Lord Xiang", "Xiang Chaos", 1, { timeout = false })
    if not ok then
        return false, "Xiang Chaos hunt failed: " .. tostring(err)
    end
    if not ensureBag("Xiang Chaos", 1) then
        return false, "Xiang Chaos did not arrive"
    end
    local bought, buyErr = Shared.buyAndWait(SHOP_MERGE, SHOP_MAP, LORDS_B, 1)
    if not bought then
        return false, LORDS_B .. " merge failed: " .. tostring(buyErr)
    end
    if not ensureBag(LORDS_B, 1) then return false, LORDS_B .. " did not arrive" end
    return true
end

local function ensureQueenFragment(q)
    if ensureBag(QUEEN, QUEEN_QTY) then return true end
    say(QUEEN .. " x" .. QUEEN_QTY)
    local updated, updateErr = Shared.updateChain(8094)
    if not updated then return false, QUEEN .. ": " .. tostring(updateErr) end
    if updateErr then say(updateErr) end
    local ok, err = Shared.huntMonster("transformation", "Queen of Monsters",
        QUEEN, QUEEN_QTY, { timeout = false, quest = q })
    if not ok then return false, QUEEN .. " hunt failed: " .. tostring(err) end
    if not ensureBag(QUEEN, QUEEN_QTY) then return false, QUEEN .. " did not arrive" end
    return true
end

local function ensureAmulet()
    if ensureBag(AMULET, 1) then return true end
    local ok, err = ensureBag(INSIGNIA, INSIGNIA_QTY)
    if not ok then
        local have = bot.inventory.count(INSIGNIA)
        return false, "need " .. INSIGNIA_QTY .. " " .. INSIGNIA
            .. ", holding " .. have
            .. "; run bots/bosses/champion-drakath.lua first (quest 8300 pays"
            .. " 5 per weekly turn-in, 4 weeks for 20), then rerun ("
            .. tostring(err) .. ")"
    end
    say(AMULET)
    local bought, buyErr = Shared.buyAndWait(SHOP_MERGE, SHOP_MAP, AMULET, 1)
    if not bought then
        return false, AMULET .. " merge failed: " .. tostring(buyErr)
    end
    if not ensureBag(AMULET, 1) then return false, AMULET .. " did not arrive" end
    return true
end

local function ensureClassQuest()
    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: " .. tostring(why)
    end
    if q.isCompleted() then return true, q end
    local accepted, acceptErr = Shared.acceptQuest(QUEST, { skip_once = true })
    if not accepted then
        if q.isCompleted() then return true, q end
        if acceptErr then
            return false, "quest " .. QUEST .. " did not accept: "
                .. tostring(acceptErr)
        end
        return false, "quest " .. QUEST .. " did not accept"
    end
    return true, accepted
end

function M.getChaosAvenger(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if ownsClass() then
        say("already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
            return false, CLASS .. " owned but rank 10 not reached"
        end
        return true
    end

    if (bot.player.level or 0) < LEVEL then
        local ok, err = Leveling.main(LEVEL)
        if not ok then
            return false, "level " .. LEVEL .. " not reached: " .. tostring(err)
        end
    end

    local storyOk, storyErr = ensureLordsOfChaos()
    if not storyOk then return false, storyErr end

    local questOk, q = ensureClassQuest()
    if not questOk then return false, q end

    if not q.isCompleted() then
        local ok, err = ensureDragonFragment(q)
        if not ok then return false, err end
        ok, err = ensureDoomskullFragment(q)
        if not ok then return false, err end
        ok, err = ensureLordsA()
        if not ok then return false, err end
        ok, err = ensureLordsB()
        if not ok then return false, err end
        ok, err = ensureQueenFragment(q)
        if not ok then return false, err end
        ok, err = ensureAmulet()
        if not ok then return false, err end

        say("turning in quest " .. QUEST)
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            return false, "quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr)
        end
        if q.waitChain then q.waitChain() end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP_CLASS, SHOP_MAP, CLASS, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    if not bot.inventory.owns(CLASS) then
        return false, CLASS .. " did not arrive after buying it"
    end
    say("acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = LABEL }) then
        return false, CLASS .. " acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getChaosAvenger

function M.main()
    local ok, err = M.getChaosAvenger({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        say(tostring(err))
        say("not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
