--- name: Celestial of Mysteries
--- keywords: celestial of mysteries, luctus in perpetuum, 10096, archangel of mysteries, infernal dianoia, azalith

-- Celestial of Mysteries, ported from Other/CelestialOfMysteries.cs:
-- quest 10096 (Luctus in Perpetuum) for the Celestial of Mysteries
-- armor. Infernal Dianoia runs first (it carries Infernal Paradise
-- and Celestial Past), then level 90, then the three Archangel of
-- Mysteries pieces the quest requires to accept bought through the
-- Infernal Paradise merge. Turn-in quantities come from the quest
-- definition at runtime: the Infernal Arena bosses under their
-- combat rules, Infernal Down through quest 10095, the Divine Will
-- off Azalith in celestialpast, and the gold vouchers bought with
-- held gold. Skua's GearStore and enhancement swaps are not
-- ported; boss fights equip the named class when owned (Dragon of
-- Time, Lord of Order, Void Highlord) and otherwise continue with
-- the equipped class, the way the Infernal Arena script does.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "CelestialOfMysteries"
local QUEST = 10096
local REWARD = "Celestial of Mysteries"
local HEAL_POTION_ID = 1749
local HEAL_POTION_SHOP = 1100
local HEAL_POTION_MAP = "embersea"

local Shared = require("lib.shared")
local Class = require("lib.class")
local Leveling = require("bots.farm.leveling")
local Voucher = require("lib.gold-voucher")
local InfernalDianoia = require("bots.story.queen-of-monsters.16-infernal-dianoia")
local InfernalParadiseMerge = require("bots.farm.merges.infernal-paradise")

-- The boss rules sip the slotted potion when hurt, so make sure the
-- slot holds a healing potion before the arena hunts: buy from the
-- embersea potion shop when the bag has none, then slot one. Same
-- prep as the Infernal Arena script.
local function prepHealingPotion()
    local slotted = engine.inventory.potion
    if slotted and (slotted.item_id == HEAL_POTION_ID
        or slotted.name == "Health Potion") then
        return
    end
    if bot.inventory.count(HEAL_POTION_ID) < 1 then
        local bought, buyErr = bot.shop(HEAL_POTION_SHOP, HEAL_POTION_MAP)
            :buyId(HEAL_POTION_ID, 25)
        if not bought then
            print(LABEL .. ": could not buy Health Potion: "
                .. tostring(buyErr) .. " (continuing with slotted potion)")
            return
        end
        local spent = 0
        while bot.inventory.count(HEAL_POTION_ID) < 1 and spent < 10000 do
            spent = spent + bot.wait(250)
        end
    end
    local started = engine.now()
    while engine.now() - started < 5000 do
        slotted = engine.inventory.potion
        if slotted and (slotted.item_id == HEAL_POTION_ID
            or slotted.name == "Health Potion") then
            bot.wait(5200)
            return
        end
        local ok, value = pcall(bot.combat.potion, HEAL_POTION_ID)
        local result = ok and value or tostring(value)
        if result == "wait" then
            bot.wait(5200)
            return
        elseif result == "cooldown" then
            return
        end
        bot.wait(200)
    end
    print(LABEL .. ": could not slot Health Potion"
        .. " (continuing with slotted potion)")
end

local function equipBest(name, fallbackSet)
    local ok, err
    if name then
        ok, err = Class.equipClass(name)
    elseif fallbackSet then
        ok, err = Class.useSet(fallbackSet)
    else
        return
    end
    if not ok then
        print(LABEL .. ": could not equip " .. tostring(name or fallbackSet)
            .. ": " .. tostring(err) .. " (continuing with equipped class)")
    end
end

local function equipHighlord()
    if bot.inventory.owns("Void HighLord (IoDA)") then
        equipBest("Void HighLord (IoDA)")
    elseif bot.inventory.owns("Void Highlord") then
        equipBest("Void Highlord")
    else
        equipBest(nil, "solo")
    end
end

-- Infernal Down through Celestial Dianoia (10095): Eudae Metanoia
-- x3, Avatar of Time's Hand and Nightstar per turn-in.
local function farmInfernalDown(quant)
    local item = "Infernal Down"
    if bot.inventory.count(item) + bot.inventory.count(item, "house") >= quant then
        return true
    end
    bot.drop.add(item)
    local monsters = {
        ["Eudae Metanoia"] = "Eudae",
        ["Avatar of Time's Hand"] = "Avatar of Time",
        ["Nightstar"] = "Aranx, Nightstar",
    }
    return Shared.cycleQuest(10095, item, quant, nil, function()
        local q = bot.quest(10095)
        local data = q.data()
        for _, need in ipairs((data and data.turnin) or {}) do
            local name = engine.inventory.nameOf(need.item)
            if not name then
                return false, "quest 10095 turn-in item "
                    .. tostring(need.item) .. " has no name"
            end
            local monster = monsters[name]
            local ok, err
            if monster then
                ok, err = Shared.huntItem("infernaldianoia",
                    { monster = monster, item = name, qty = need.qty },
                    { quest = q, timeout = false })
            else
                ok, err = bot.hunt(name, need.qty,
                    { map = "infernaldianoia", quest = q, timeout = false })
            end
            if not ok then return false, err end
        end
        return true
    end)
end

local BOSSES = {
    ["Duo's Dinner"] = { map = "infernalarena", monster = "Deadly Duo",
        rules = "rules.deadly-duo", setup = function() equipBest(nil, "solo") end },
    ["Cervus Dente"] = { map = "infernalarena", monster = "Cervus Malus",
        rules = "rules.cervus-malus", setup = function() equipBest(nil, "solo") end },
    ["Infernal Incantation"] = { map = "infernalarena", monster = "Key of Sholemoh",
        rules = "rules.key-of-sholemoh",
        setup = function() equipBest("Dragon of Time", "solo") end },
    ["Scythe Shard"] = { map = "infernalarena", monster = "Azalith's Scythe",
        rules = "rules.azaliths-scythe", untargeted = true,
        setup = function() equipBest("Lord of Order", "dodge") end },
    ["Champion's Seal"] = { map = "infernalarena", monster = "Na'al",
        rules = "rules.naal", setup = equipHighlord },
    ["The Divine Will"] = { map = "celestialpast", monster = "Azalith",
        cell = "r11a", pad = "Left",
        setup = function() equipBest(nil, "dodge") end },
}

local function bossStep(item, qty, spec, q)
    return function()
        if spec.rules then bot.combat.rules(spec.monster, spec.rules) end
        if spec.setup then spec.setup() end
        local need = { monster = spec.monster, item = item, qty = qty,
            cell = spec.cell, pad = spec.pad }
        return Shared.huntItem(spec.map, need,
            { quest = q, timeout = false, untargeted = spec.untargeted })
    end
end

local function buildSteps(q)
    local data = q.data()
    local steps = {}
    for _, need in ipairs((data and data.turnin) or {}) do
        local name = engine.inventory.nameOf(need.item)
        if not name then
            return nil, "quest " .. QUEST .. " turn-in item "
                .. tostring(need.item) .. " has no name"
        end
        local qty = need.qty or 1
        if name == "Gold Voucher 500k" then
            steps[#steps + 1] = { run = function()
                local ok, err = Voucher.buy("500k", qty)
                if not ok then return false, err end
                return Shared.ensureBag(name, qty)
            end }
        elseif name == "Infernal Down" then
            steps[#steps + 1] = { run = function()
                return farmInfernalDown(qty)
            end }
        elseif BOSSES[name] then
            steps[#steps + 1] = { run = bossStep(name, qty, BOSSES[name], q) }
        else
            return nil, "no farm known for turn-in item " .. name
        end
    end
    return steps
end

local ACCEPT_PIECES = {
    "Archangel of Mysteries",
    "Archangel of Mysteries Helm",
    "Archangel of Mysteries Wings",
}

local function acquire()
    if bot.inventory.owns(REWARD) then
        print(LABEL .. ": already owned")
        return true
    end

    if not InfernalDianoia.main() then
        return false, "Infernal Dianoia storyline did not complete"
    end

    if not Leveling.farm(90) then
        return false, "level 90 required for quest " .. QUEST
    end

    local q = bot.quest(QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. QUEST .. " did not load: " .. tostring(why)
    end

    for _, piece in ipairs(ACCEPT_PIECES) do
        if not bot.inventory.owns(piece) then
            local ok = InfernalParadiseMerge.buy(piece, 1)
            if not ok then
                return false, piece .. " merge buy failed"
            end
        end
        local bagged, bagErr = Shared.ensureBag(piece, 1)
        if not bagged then
            return false, piece .. " not in the bag: " .. tostring(bagErr)
        end
    end

    prepHealingPotion()

    local steps, buildErr = buildSteps(q)
    if not steps then return false, buildErr end

    local ok, err = Class.runQuest(QUEST, steps, { register_rewards = true })
    if not ok then return false, err end
    if not bot.inventory.owns(REWARD) then
        return false, REWARD .. " did not arrive after quest " .. QUEST
    end
    print(LABEL .. ": acquired")
    return true
end

M.getCelestialOfMysteries = acquire
M.acquire = acquire

function M.main()
    local ok, err = acquire()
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
