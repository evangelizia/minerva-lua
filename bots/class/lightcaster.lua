--- name: LightCaster Class
--- keywords: lightcaster, class, aranx, celestial arena, lightmage
--- select[Rank up to 10]: Yes, No
--- select[Spend ACs]: No, Yes

-- LightCaster class unlock, ported from Other/Classes/LightCaster.cs
-- (GetLC): the Guardian of Spirits' Blade, Avatar Of Death's Scythe,
-- Lance of Time, Burning Blade, LightMage (not ranked up) and Burning
-- Blade of Abezeth first, then accept quest 6495 and hunt Aranx in
-- celestialarenad for Aranx's Pure Light; the turn-in reward is the
-- class. Skua farms experience to level 80 before the hunt; this
-- wrapper requires level 80 instead of choosing an experience farm.
-- The LightMage step spends 1000 AdventureCoins on the Evolved
-- LightCaster armor unless opts.lightMage = false skips it (whether
-- Aranx's drop is class-gated is unverified; Skua buys LightMage
-- first, so skipping is the exception, not the default).
--
-- M.getLightCaster(opts) is exported for scripts that need the class;
-- opts.rankUp (default true) ranks it to 10 after the turn-in, and also
-- ranks an already-owned copy. opts.coins (default false) allows the
-- LightMage armor purchase. opts.lightMage (default true) runs the
-- LightMage step.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local GuardianBlade = require("bots.items.boosted.guardian-of-spirits-blade")
local DeathScythe = require("bots.items.boosted.avatar-of-deaths-scythe")
local LanceOfTime = require("bots.items.boosted.lance-of-time")
local BurningBlade = require("bots.items.boosted.burning-blade")
local LightMage = require("bots.class.light-mage")
local BurningBladeOfAbezeth = require("bots.items.boosted.burning-blade-of-abezeth")

local CLASS = "LightCaster"
local QUEST = 6495
local MAP = "celestialarenad"
local MONSTER = "Aranx"
local PURE_LIGHT = "Aranx's Pure Light"
local REQUIRED_LEVEL = 80

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned(name)
    return bot.inventory.owns(name)
end

function M.getLightCaster(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned(CLASS) then
        print("LightCaster: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "LightCaster" }) then
            return false, "LightCaster owned but rank 10 not reached"
        end
        return true
    end

    local level = bot.player.level or 0
    if level < REQUIRED_LEVEL then
        return false, "level " .. REQUIRED_LEVEL .. " required for quest "
            .. QUEST .. " (have " .. level .. "); level up first"
    end

    local prerequisites = {
        { "Guardian of Spirits' Blade", GuardianBlade.main },
        { "Avatar Of Death's Scythe", DeathScythe.main },
        { "Lance of Time", LanceOfTime.main },
        { "Burning Blade", BurningBlade.main },
    }
    if opts.lightMage ~= false then
        prerequisites[#prerequisites + 1] = { "LightMage", function()
            return LightMage.getLightMage({
                rankUp = false,
                coins = opts.coins == true,
            })
        end }
    end
    prerequisites[#prerequisites + 1] = { "Burning Blade of Abezeth",
        BurningBladeOfAbezeth.main }

    for _, prerequisite in ipairs(prerequisites) do
        local name, acquire = prerequisite[1], prerequisite[2]
        print("LightCaster: acquiring " .. name)
        local called, ok, err = pcall(acquire)
        if not called then
            return false, name .. " failed: " .. tostring(ok)
        end
        if not ok then
            return false, name .. " did not complete"
                .. (err and (": " .. tostring(err)) or "")
        end
    end

    local quest = bot.quest(QUEST)
    local known, why = quest.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: " .. tostring(why)
    end
    local need = quest.data().turnin[1]

    bot.drop.add(CLASS)
    bot.drop.add(PURE_LIGHT)

    local q, acceptErr = Shared.acceptQuest(QUEST, { skip_once = true })
    if not q then
        return false, "quest " .. QUEST .. " did not accept: "
            .. tostring(acceptErr)
    end

    print("LightCaster: hunting " .. MONSTER .. " in " .. MAP
        .. " for Aranx's Pure Light")
    local hunted, huntErr = Shared.huntItem(MAP, {
        monster = MONSTER, item = need.item, qty = need.qty or 1,
    }, { quest = q, timeout = false })
    if not hunted then
        return false, "Aranx hunt failed: " .. tostring(huntErr)
    end

    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. QUEST .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not owned(CLASS)
        and not Shared.waitFor(CLASS, 1, { timeout = 5000 }) then
        return false, "LightCaster did not arrive after the turn-in"
    end
    print("LightCaster: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "LightCaster" }) then
        return false, "LightCaster acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getLightCaster

function M.main()
    local ok, err = M.getLightCaster({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
        coins = input("Spend ACs", "No") == "Yes",
    })
    if not ok then
        print("LightCaster: " .. tostring(err))
        print("LightCaster: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
