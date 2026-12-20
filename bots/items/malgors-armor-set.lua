--- name: Malgor's Armor Set
--- keywords: malgor's armor set, malgors armor set, malgor set, malgor the shadowlord, shadowlord's helm, build malgor's armor set, shadows of war, mana cradle

-- Malgor's Armor Set, ported from Other/Armor/MalgorsArmorSet.cs
-- in refs/skua-scripts: merges the six prerequisite armors in
-- their Shadows of War shops (Timestream Ravager, ShadowFlame
-- Defender, Mana Guardian, Dark Dragon Slayer, Mystical
-- Devotee of Mana and Dragon's Tear; each merge bot runs the
-- story chapters it needs first), buys Gold Voucher 500k x30,
-- then turns in Build Malgor's Armor Set (9127) for Malgor the
-- ShadowLord and ShadowLord's Helm. Quest items are drawn from
-- the bank before the turn-in. Skua's GearStore and its
-- EquipClass swaps are not ported, as in the other ports:
-- fights use the equipped class, so bring a solo-capable one
-- for the boss hunts along the way (Malgor, The Mainyu).

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "MalgorsArmorSet"

local Shared = require("lib.shared")
local Voucher = require("lib.gold-voucher")
local SoWStory = require("bots.story.shadows-of-war.00-shadows-of-war")
local DeadLines = require("bots.farm.merges.deadlines")
local ShadowflameFinale = require("bots.farm.merges.shadowflame-finale")
local Timekeep = require("bots.farm.merges.timekeep")
local Streamwar = require("bots.farm.merges.streamwar")
local WorldsCore = require("bots.farm.merges.worlds-core")
local ManaCradle = require("bots.farm.merges.mana-cradle")

local SET_ITEMS = { "Malgor the ShadowLord", "ShadowLord's Helm" }
local QUEST_ITEMS = {
    "Timestream Ravager", "ShadowFlame Defender", "Mana Guardian",
    "Dark Dragon Slayer", "Mystical Devotee of Mana", "Dragon's Tear",
}
local VOUCHERS = 30

local function ownsSet()
    for _, item in ipairs(SET_ITEMS) do
        if not bot.inventory.owns(item) then return false end
    end
    return true
end

function M.getSet()
    if ownsSet() then
        print(LABEL .. ": already owned")
        return true
    end

    local merges = {
        { module = DeadLines, item = "Timestream Ravager" },
        { module = ShadowflameFinale, item = "ShadowFlame Defender" },
        { module = Timekeep, item = "Mana Guardian" },
        { module = Streamwar, item = "Dark Dragon Slayer" },
        { module = WorldsCore, item = "Mystical Devotee of Mana" },
        { module = ManaCradle, item = "Dragon's Tear" },
    }
    for _, merge in ipairs(merges) do
        print(LABEL .. ": merging " .. merge.item)
        if not merge.module.buy(merge.item, 1) then
            return false, merge.item .. " merge failed"
        end
    end

    -- 9127 unlocks at the end of the Mana Cradle story; the
    -- merges above run their own story gates, but a fully
    -- pre-owned prerequisite set skips theirs, so run it here.
    local ok, err = pcall(function() return SoWStory.through(21) end)
    if not ok then
        return false, "Shadows of War story did not complete: "
            .. tostring(err)
    end

    local bought, buyErr = Voucher.buy("500k", VOUCHERS)
    if not bought then
        return false, "Gold Voucher 500k x" .. VOUCHERS .. ": "
            .. tostring(buyErr)
    end
    for _, item in ipairs(QUEST_ITEMS) do
        local held, holdErr = Shared.ensureBag(item, 1)
        if not held then
            return false, item .. " not in the bag before quest 9127: "
                .. tostring(holdErr)
        end
    end
    local held, holdErr = Shared.ensureBag("Gold Voucher 500k", VOUCHERS)
    if not held then
        return false, "Gold Voucher 500k not in the bag before "
            .. "quest 9127: " .. tostring(holdErr)
    end

    local q, acceptErr = Shared.acceptQuest(9127)
    if not q then
        return false, "quest 9127 did not accept: " .. tostring(acceptErr)
    end
    local before = {}
    for _, item in ipairs(SET_ITEMS) do
        before[item] = bot.inventory.count(item)
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest 9127 turn-in failed: " .. tostring(turnErr)
    end
    for _, item in ipairs(SET_ITEMS) do
        if not Shared.waitFor(item, before[item] + 1, { timeout = 5000 }) then
            return false, item .. " did not arrive after quest 9127"
        end
    end
    return true
end

M.acquire = M.getSet
M.doAll = M.getSet

function M.main()
    local ok, err = M.getSet()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
        return false
    end
    print(LABEL .. ": acquired")
    return true
end

if IS_MAIN then
    M.main()
end

return M
