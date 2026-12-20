--- name: Silver Exalted Paladin
--- keywords: silver exalted paladin, sep, paladin class, dragonheart, scroll, exo paladin

-- Silver Exalted Paladin class, ported from
-- Good/SilverExaltedPaladin.cs: the dragonheart chain 7580-7586
-- (slot 359), seven Ancient Paladin Chests, five scrolls whose
-- reward choices are banked, then Paladin Armor Found from
-- General Drox for the class itself. The scroll picks follow
-- Skua's EnsureCompleteChoose: the first choice reward not
-- already owned. Rewards are banked after each scroll, the way
-- Skua banks them. Awescended turns the class in once, so a
-- rerun after that farms 7586 again (scrolls skip as completed).

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "SilverExaltedPaladin"
local CLASS = "Silver Exalted Paladin"

local Shared = require("lib.shared")
local Class = require("lib.class")

local SCROLL_BANK = {
    [7581] = { "Silver Exalted Helmet", "Silver Exalted Visor" },
    [7582] = { "Silver Exalted Winged Helm", "Silver Exalted Winged Visor" },
    [7583] = { "Silver Exalted Haloed Wings" },
    [7584] = { "Silver Exalted Paladin Spear",
        "Silver Exalted Paladin Poleaxe", "Silver Exalted Spears of Light" },
    [7585] = { "Silver Exalted Paladin Blade", "Silver Exalted Paladin Axe" },
}

local function bankNames(names)
    for _, name in ipairs(names or {}) do
        if bot.inventory.count(name) > 0 then
            local ok, err = bot.inventory.bankDeposit(name)
            if not ok then
                print(LABEL .. ": could not bank " .. name .. ": "
                    .. tostring(err))
            end
        end
    end
end

local function pickChoice(questId)
    local q = bot.quest(questId)
    local known = q.ensureKnown()
    if not known then return nil end
    local data = q.data()
    local choices = data and data.reward_items
        and data.reward_items.itemsC or {}
    for _, choice in ipairs(choices) do
        if not bot.inventory.owns(choice.item_id or choice.name) then
            return choice.item_id
        end
    end
    return choices[1] and choices[1].item_id or nil
end

local function runScroll(questId, steps)
    local ok, err = Class.runQuest(questId, steps,
        { choice = pickChoice(questId) })
    if not ok then return false, err end
    bankNames(SCROLL_BANK[questId])
    return true
end

local function acquire()
    if bot.inventory.owns(CLASS) then
        print(LABEL .. ": already owned")
        return true
    end
    bot.drop.add(CLASS)

    if not Shared.chainCompleted(bot.quest(7586)) then
        local ok, err = Class.runQuest(7580, {
            { map = "dragonheart", cell = "r3", pad = "Left",
                item = "Ancient Paladin Chest 1", qty = 1 },
            { map = "dragonheart", cell = "r5", pad = "Left",
                item = "Ancient Paladin Chest 2", qty = 1 },
            { map = "dragonheart", cell = "r7", pad = "Left",
                item = "Ancient Paladin Chest 3", qty = 1 },
            { map = "dragonheart", cell = "r9", pad = "Left",
                item = "Ancient Paladin Chest 4", qty = 1 },
            { map = "dragonheart", cell = "r10", pad = "Left",
                monster = "Tempest Dracolich",
                item = "Ancient Paladin Chest 5", qty = 1 },
            { map = "dragonheart", cell = "r11", pad = "Left",
                monster = "Granite Dracolich",
                item = "Ancient Paladin Chest 6", qty = 1 },
            { map = "dragonheart", cell = "r12", pad = "Left",
                monster = "Avatar of Desolich",
                item = "Ancient Paladin Chest 7", qty = 1 },
        })
        if not ok then return false, err end

        local scrolls = {
            { 7581, { { map = "ectocave", monster = "Ichor Dracolich",
                item = "Sticky Paladin Helm", qty = 1 } } },
            { 7582, { { map = "frozenruins", monster = "Frostdeep Dweller",
                item = "Paladin Helmet Wings", qty = 1 } } },
            { 7583, { { map = "thirdspell",
                monster = "Great Solar Elemental",
                item = "Wings Found", qty = 1 } } },
            { 7584, { { map = "table", monster = "Roach",
                item = "Paladin Polearm Found", qty = 1 } } },
            { 7585, { { map = "dracocon", monster = "Singer",
                item = "Paladin Weapon Found", qty = 1 } } },
        }
        for _, scroll in ipairs(scrolls) do
            ok, err = runScroll(scroll[1], scroll[2])
            if not ok then return false, err end
        end
    end

    -- 7586 always runs: Awescended consumes the class item, so a
    -- completed slot alone does not mean the class is here.
    local ok, err = Class.runQuest(7586, {
        { map = "warhorc", monster = "General Drox",
            item = "Paladin Armor Found", qty = 1 },
    }, { skipCompleted = false })
    if not ok then return false, err end
    if not bot.inventory.owns(CLASS) then
        Shared.withdrawBank(CLASS)
    end
    if not bot.inventory.owns(CLASS) then
        if not Shared.waitFor(CLASS, 1, { timeout = 10000 }) then
            return false, CLASS .. " did not arrive after quest 7586"
        end
    end
    print(LABEL .. ": acquired")
    return true
end

M.getSilverExaltedPaladin = acquire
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
