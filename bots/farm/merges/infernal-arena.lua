--- name: Infernal Arena Merge
--- keywords: infernal arena merge, scythe of azalith, azalith, scythe shard, infernalarena, cervus dente, infernal incantation, champion's seal
--- select[Item]: Scythe of Azalith
--- input[Quantity]: number, 1

-- Infernal Arena merge shop (2334 in infernalarena), ported from
-- Other/MergeShops/InfernalArenaMerge.cs. Only the Scythe of
-- Azalith row is taught: its costs come from the shop row at
-- runtime through lib.merge, the Infernal Arena story runs first,
-- and the five arena ingredients hunt under their combat rules
-- with the class setups the Celestial of Mysteries script uses
-- for the same bosses. Other rows of the shop stop the buy
-- instead of guessing until their ingredients are taught here.
-- The arena boss rules sip the slotted potion when hurt, so a
-- Health Potion is slotted before the story and hunts, the same
-- prep as the Celestial of Mysteries script.

local IS_MAIN = bot.isMain()

local LABEL = "InfernalArenaMerge"
local HEAL_POTION_ID = 1749
local HEAL_POTION_SHOP = 1100
local HEAL_POTION_MAP = "embersea"

local Shared = require("lib.shared")
local Class = require("lib.class")
local InfernalArenaStory = require("bots.story.queen-of-monsters.12-infernal-arena")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

-- The boss rules sip the slotted potion when hurt, so make sure the
-- slot holds a healing potion before the arena hunts: buy from the
-- embersea potion shop when the bag has none, then slot one. Same
-- prep as the Celestial of Mysteries script.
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

local storyDone = false
local function prerequisites()
    if storyDone then return true end
    prepHealingPotion()
    local called, result = pcall(function() return InfernalArenaStory.main() end)
    storyDone = called and result ~= false
    if not storyDone then
        print(LABEL .. ": Infernal Arena story did not complete: "
            .. tostring(result))
    end
    return storyDone
end

-- One arena boss ingredient: publish its combat rules, run its
-- class setup, then hunt by item. Azalith's Scythe dodges every
-- targeted cast, so its hunt casts untargeted.
local function bossFarm(spec)
    return function(item, quant)
        if owned(item) >= quant then return true end
        if spec.rules then bot.combat.rules(spec.monster, spec.rules) end
        if spec.setup then spec.setup() end
        local ok, err = Shared.huntItem(spec.map,
            { monster = spec.monster, item = item, qty = quant },
            { timeout = false, untargeted = spec.untargeted })
        if not ok then return false, err end
        return true
    end
end

local Merge = require("lib.merge").create({
    label = "Infernal Arena Merge",
    shop = 2334,
    map = "infernalarena",
    defaultItem = "Scythe of Azalith",
    prerequisites = prerequisites,
    ingredients = {
        ["Gold Voucher 500k"] = { kind = "voucher", size = "500k" },
        ["Infernal Incantation"] = { kind = "farm", farm = bossFarm({
            map = "infernalarena", monster = "Key of Sholemoh",
            rules = "rules.key-of-sholemoh",
            setup = function() equipBest("Dragon of Time", "solo") end }) },
        ["Scythe Shard"] = { kind = "farm", farm = bossFarm({
            map = "infernalarena", monster = "Azalith's Scythe",
            rules = "rules.azaliths-scythe", untargeted = true,
            setup = function() equipBest("Lord of Order", "dodge") end }) },
        ["Champion's Seal"] = { kind = "farm", farm = bossFarm({
            map = "infernalarena", monster = "Na'al",
            rules = "rules.naal", setup = equipHighlord }) },
        ["Duo's Dinner"] = { kind = "farm", farm = bossFarm({
            map = "infernalarena", monster = "Deadly Duo",
            rules = "rules.deadly-duo",
            setup = function() equipBest(nil, "solo") end }) },
        ["Cervus Dente"] = { kind = "farm", farm = bossFarm({
            map = "infernalarena", monster = "Cervus Malus",
            rules = "rules.cervus-malus",
            setup = function() equipBest(nil, "solo") end }) },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
