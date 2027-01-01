--- name: Hollowborn Lich King
--- keywords: hollowborn lich king, lich king, hollowbon, hollowborn, hollowdeep, lae, draftless, flow stress, heat treatment, ultimate lich king, soul fragment, lich king fragment, legion, undead
--- select[Reward]: Hollowborn Lich King, Hollowborn Lich King's Horns, Hollowborn Lich King's Hood, Hollowborn Lich King's Cloak, All

-- Hollowborn Lich King, ported from Hollowborn/
-- HollowbornLichKing (CoreHollowbornLichKing). Quests 9637
-- Draftless, 9638 Flow Stress and 9639 Heat Treatment in
-- hollowdeep (Lae). Draftless takes 100 Legion Tokens, 50
-- Undead Energy and 25 Hollow Souls, and pays one Soul Fragment
-- plus a choice of three Hollowborn pieces. Flow Stress takes
-- 1,000 Legion Tokens, 1 Soul Sand and 6 Soul Fragments, and
-- pays one Lich King Fragment plus a choice of five pieces.
-- Heat Treatment takes 10,000 Legion Tokens, 1 Soul Essence, 24
-- Soul Fragments and 6 Lich King Fragments, and pays a choice of
-- the four Hollowborn Lich King pieces. Reward picks one of the
-- four, and All turns in until all four are owned.
--
-- Accept needs level 85, Lae's Hardcore Contract (quest 7556),
-- Ultimate Lich King (10,000 Legion Tokens) and Ultimate Lich
-- King Helm (5,000 Legion Tokens) from the Undead Legion Merge
-- (shop 238 in underworld); Draftless also needs Undead Champion
-- (50,000 gold at shop 216 in underworld, after joining the
-- Legion). Reused: the contract (bots/items/boosted/
-- radiant-goddess-of-war), joining the Legion, the Legion Token
-- farm, leveling, gold, Mine Crafting for Undead Energy, and
-- Soul Sand and Soul Essence (bots/farm/materials).
--
-- Counterblow (quest 9640) and the Draftless and Flow Stress side
-- rewards are not farmed. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "HollowbornLichKing"

local Shared = require("lib.shared")
local Radiant = require("bots.items.boosted.radiant-goddess-of-war")
local Leveling = require("bots.farm.leveling")
local JoinLegion = require("bots.join-legion")
local LegionToken = require("bots.farm.legion.legion-token")
local GoldFarm = require("bots.farm.gold-farm")
local MineCrafting = require("lib.minecrafting")
local SoulSand = require("bots.farm.materials.soul-sand")
local SoulEssence = require("bots.farm.materials.soul-essence")

local DRAFTLESS = 9637
local FLOW_STRESS = 9638
local HEAT_TREATMENT = 9639

local TOKEN = "Legion Token"
local SOUL_FRAGMENT = "Soul Fragment"
local LICH_FRAGMENT = "Lich King Fragment"
local SOUL_SAND = "Soul Sand"
local SOUL_ESSENCE = "Soul Essence"
local CONTRACT = "Lae's Hardcore Contract"
local UNDEAD_CHAMPION = "Undead Champion"
local ULTIMATE = "Ultimate Lich King"
local ULTIMATE_HELM = "Ultimate Lich King Helm"
local LEGION_SHOP = 216
local LEGION_MERGE = 238
local LEGION_MAP = "underworld"

local REWARDS = {
    "Hollowborn Lich King",
    "Hollowborn Lich King's Horns",
    "Hollowborn Lich King's Hood",
    "Hollowborn Lich King's Cloak",
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function say(text)
    print(LABEL .. ": " .. text)
end

local function owned(item)
    return bot.inventory.owns(item)
end

local function chainDone(id)
    return Shared.chainCompleted(bot.quest(id))
end

local function experience(level)
    if (bot.player.level or 0) >= level then return true end
    say("farming experience to level " .. level)
    local ok, err = Leveling.main(level)
    if not ok then return false, err end
    return true
end

local function ensureTokens(amount, why)
    local held = bot.inventory.count(TOKEN)
    if held >= amount then return true end
    say("farming " .. TOKEN .. " to " .. amount .. " (" .. why .. ")")
    local ok, err = LegionToken.main(amount)
    if not ok then
        return false, TOKEN .. " farm did not reach " .. amount
    end
    return true
end

local function ensureContract()
    local ok, err = Radiant.ensureHardcoreContract()
    if not ok then return false, CONTRACT .. ": " .. tostring(err) end
    local bagged, bagErr = Radiant.ensureBagItem(CONTRACT, 1)
    if not bagged then return false, CONTRACT .. ": " .. tostring(bagErr) end
    return true
end

local function ensureUndeadChampion()
    if owned(UNDEAD_CHAMPION) then
        local bagged, bagErr = Radiant.ensureBagItem(UNDEAD_CHAMPION, 1)
        if not bagged then return false, UNDEAD_CHAMPION .. ": "
            .. tostring(bagErr) end
        return true
    end
    if not JoinLegion.join() then
        return false, "could not join the Legion"
    end
    say("buying " .. UNDEAD_CHAMPION .. " (50,000 gold)")
    if (tonumber(bot.player.gold) or 0) < 50000 then
        local ok, err = GoldFarm.farm(50000)
        if not ok then return false, "gold farm stopped short of 50,000" end
    end
    local bought, buyErr = Shared.buyAndWait(LEGION_SHOP, LEGION_MAP,
        UNDEAD_CHAMPION, 1)
    if not bought then
        return false, UNDEAD_CHAMPION .. " buy failed: " .. tostring(buyErr)
    end
    local bagged, bagErr = Radiant.ensureBagItem(UNDEAD_CHAMPION, 1)
    if not bagged then return false, UNDEAD_CHAMPION .. ": "
        .. tostring(bagErr) end
    return true
end

local function ensureUltimateLichKing()
    local need = 0
    if not owned(ULTIMATE) then need = need + 10000 end
    if not owned(ULTIMATE_HELM) then need = need + 5000 end
    if need > 0 then
        local ok, err = ensureTokens(bot.inventory.count(TOKEN) + need,
            "Ultimate Lich King")
        if not ok then return false, err end
    end
    if not owned(ULTIMATE) then
        local bought, buyErr = Shared.buyAndWait(LEGION_MERGE, LEGION_MAP,
            ULTIMATE, 1)
        if not bought then
            return false, ULTIMATE .. " merge failed: " .. tostring(buyErr)
        end
    end
    if not owned(ULTIMATE_HELM) then
        local bought, buyErr = Shared.buyAndWait(LEGION_MERGE, LEGION_MAP,
            ULTIMATE_HELM, 1)
        if not bought then
            return false, ULTIMATE_HELM .. " merge failed: "
                .. tostring(buyErr)
        end
    end
    for _, item in ipairs({ ULTIMATE, ULTIMATE_HELM }) do
        local bagged, bagErr = Radiant.ensureBagItem(item, 1)
        if not bagged then return false, item .. ": " .. tostring(bagErr) end
    end
    return true
end

local function draftlessOnce()
    local q, acceptErr = Shared.acceptQuest(DRAFTLESS, { skip_once = true })
    if not q then
        return false, "quest " .. DRAFTLESS .. " did not accept: "
            .. tostring(acceptErr)
    end
    local ok, err = ensureTokens(bot.inventory.count(TOKEN) + 100,
        "Draftless")
    if not ok then return false, err end

    local energyTarget = bot.inventory.count("Undead Energy") + 50
    if bot.inventory.count("Undead Energy") < energyTarget then
        Shared.ensureBag("Undead Energy", energyTarget)
    end
    if bot.inventory.count("Undead Energy") < energyTarget then
        local unlocked, unlockErr = MineCrafting.unlock()
        if not unlocked then
            return false, "Mine Crafting unlock: " .. tostring(unlockErr)
        end
        bot.drop.add("Undead Energy")
        ok, err = Shared.huntInCell("battleunderb", "Enter", "Spawn", nil,
            "Undead Energy", energyTarget, { timeout = false, quest = q })
        if not ok then return false, "Undead Energy hunt failed: "
            .. tostring(err) end
    end

    local soulTarget = bot.inventory.count("Hollow Soul") + 25
    if bot.inventory.count("Hollow Soul") < soulTarget then
        Shared.ensureBag("Hollow Soul", soulTarget)
    end
    if bot.inventory.count("Hollow Soul") < soulTarget then
        bot.drop.add("Hollow Soul")
        ok, err = Shared.huntInCell("shadowrealm", "r9", "Left", nil,
            "Hollow Soul", soulTarget, { timeout = false, quest = q })
        if not ok then return false, "Hollow Soul hunt failed: "
            .. tostring(err) end
    end

    local before = bot.inventory.count(SOUL_FRAGMENT)
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. DRAFTLESS .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not Shared.waitFor(SOUL_FRAGMENT, before + 1, { timeout = 5000 }) then
        return false, SOUL_FRAGMENT .. " did not arrive after Draftless"
    end
    return true
end

local function ensureSoulFragments(qty)
    if Shared.ensureBag(SOUL_FRAGMENT, qty) then return true end
    while bot.inventory.count(SOUL_FRAGMENT) < qty do
        local ok, err = draftlessOnce()
        if not ok then return false, err end
        say(SOUL_FRAGMENT .. " " .. bot.inventory.count(SOUL_FRAGMENT)
            .. "/" .. qty)
    end
    return true
end

local function flowStressOnce()
    local q, acceptErr = Shared.acceptQuest(FLOW_STRESS, { skip_once = true })
    if not q then
        return false, "quest " .. FLOW_STRESS .. " did not accept: "
            .. tostring(acceptErr)
    end
    local ok, err = ensureTokens(bot.inventory.count(TOKEN) + 1000,
        "Flow Stress")
    if not ok then return false, err end
    ok, err = ensureSoulFragments(bot.inventory.count(SOUL_FRAGMENT) + 6)
    if not ok then return false, err end
    local sandTarget = bot.inventory.count(SOUL_SAND) + 1
    if bot.inventory.count(SOUL_SAND) < sandTarget then
        ok, err = SoulSand.farm(sandTarget)
        if not ok then return false, SOUL_SAND .. ": " .. tostring(err) end
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. FLOW_STRESS .. " turn-in failed: "
            .. tostring(turnErr)
    end
    return true
end

local function ensureLichFragments(qty)
    if Shared.ensureBag(LICH_FRAGMENT, qty) then return true end
    if not chainDone(DRAFTLESS) then
        local ok, err = draftlessOnce()
        if not ok then return false, err end
    end
    if not chainDone(FLOW_STRESS) then
        local ok, err = flowStressOnce()
        if not ok then return false, err end
    end
    while bot.inventory.count(LICH_FRAGMENT) < qty do
        local ok, err = flowStressOnce()
        if not ok then return false, err end
        say(LICH_FRAGMENT .. " " .. bot.inventory.count(LICH_FRAGMENT)
            .. "/" .. qty)
    end
    return true
end

local function heatTreatmentOnce(choice)
    local q, acceptErr = Shared.acceptQuest(HEAT_TREATMENT,
        { skip_once = true })
    if not q then
        return false, "quest " .. HEAT_TREATMENT .. " did not accept: "
            .. tostring(acceptErr)
    end
    local ok, err = ensureTokens(bot.inventory.count(TOKEN) + 10000,
        "Heat Treatment")
    if not ok then return false, err end
    local essenceTarget = bot.inventory.count(SOUL_ESSENCE) + 1
    if bot.inventory.count(SOUL_ESSENCE) < essenceTarget then
        ok, err = SoulEssence.farm(essenceTarget)
        if not ok then return false, SOUL_ESSENCE .. ": " .. tostring(err) end
    end
    ok, err = ensureSoulFragments(bot.inventory.count(SOUL_FRAGMENT) + 24)
    if not ok then return false, err end
    ok, err = ensureLichFragments(bot.inventory.count(LICH_FRAGMENT) + 6)
    if not ok then return false, err end
    local turned, turnErr = Shared.turnIn(q, { choice = choice,
        register_rewards = true })
    if not turned then
        return false, "quest " .. HEAT_TREATMENT .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not bot.inventory.owns(choice) then
        return false, choice .. " did not arrive after Heat Treatment"
    end
    return true
end

local function prepare()
    local ok, err = experience(85)
    if not ok then return false, err end
    if not JoinLegion.join() then
        return false, "could not join the Legion"
    end
    ok, err = ensureContract()
    if not ok then return false, err end
    ok, err = ensureUndeadChampion()
    if not ok then return false, err end
    ok, err = ensureUltimateLichKing()
    if not ok then return false, err end
    if not chainDone(DRAFTLESS) then
        say("completing Draftless to open the chain")
        ok, err = draftlessOnce()
        if not ok then return false, err end
    end
    if not chainDone(FLOW_STRESS) then
        say("completing Flow Stress to open the chain")
        ok, err = flowStressOnce()
        if not ok then return false, err end
    end
    return true
end

local function allOwned()
    for _, name in ipairs(REWARDS) do
        if not bot.inventory.owns(name) then return false end
    end
    return true
end

-- reward is one of REWARDS or "All".
function M.acquire(reward)
    reward = reward or REWARDS[1]
    if reward ~= "All" and not M.isReward(reward) then
        return false, "unknown reward: " .. tostring(reward)
    end
    if reward == "All" then
        if allOwned() then
            say("already owned the full set")
            return true
        end
    elseif owned(reward) then
        say("already owned " .. reward)
        return true
    end
    local ok, err = prepare()
    if not ok then return false, err end
    while true do
        local choice
        if reward == "All" then
            if allOwned() then break end
            for _, name in ipairs(REWARDS) do
                if not owned(name) then choice = name break end
            end
        else
            if owned(reward) then break end
            choice = reward
        end
        ok, err = heatTreatmentOnce(choice)
        if not ok then return false, err end
        say(choice .. " acquired")
    end
    say("done")
    return true
end

function M.isReward(name)
    for _, item in ipairs(REWARDS) do
        if item == name then return true end
    end
    return false
end

M.getLichKing = M.acquire

function M.main()
    local reward = input("Reward", REWARDS[1])
    local ok, err = M.acquire(reward)
    if not ok then
        say(tostring(err))
        say("not acquired")
        return false
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
