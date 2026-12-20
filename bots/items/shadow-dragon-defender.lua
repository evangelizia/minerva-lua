--- name: Shadow Dragon Defender
--- keywords: shadow dragon defender, sdd, manticore cub pet, mysterious egg, hatch the egg, armor

-- Shadow Dragon Defender, ported from
-- Other/ShadowDragonDefender.cs and
-- Story/7DeadlyDragons/Extra/HatchTheEgg.cs: own the Mysterious
-- Egg (bots/items/mysterious-egg), run the hatch chain 6901-6914
-- (slot 308) for the Manticore Cub Pet, buy the armor at shop
-- 1728 in mysteriousegg (the pet is the shop unlock), then bank
-- the pet again. Awescended turns the armor in once.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "ShadowDragonDefender"
local ARMOR = "Shadow Dragon Defender"
local PET = "Manticore Cub Pet"
local EGG = "Mysterious Egg"
local SHOP = 1728
local SHOP_MAP = "mysteriousegg"

local Shared = require("lib.shared")
local Class = require("lib.class")
local MysteriousEgg = require("bots.items.mysterious-egg")

local function runQuest(id, steps)
    local ok, err = Class.runQuest(id, steps)
    if not ok then return false, err end
    return true
end

local function hatch()
    if Shared.chainCompleted(bot.quest(6914)) and bot.inventory.owns(PET) then
        return true
    end
    if not bot.inventory.owns(EGG) then
        if not MysteriousEgg.main() then
            return false, "Mysterious Egg did not arrive"
        end
    end
    bot.drop.add(EGG)
    bot.drop.add(PET)

    local hunts = {
        { 6901, { map = "volcano", monster = "Lava Golem",
            item = "Lava Golem Chunk", qty = 10 } },
        { 6902, { map = "embersea", monster = "Living Lava",
            item = "Ever-Hot Lava", qty = 5 } },
        { 6903, { map = "ashfallcamp", monster = "Lava Dragoblin",
            item = "Dragon Meat", qty = 10 } },
        { 6904, { map = "gilead", monster = "Water Elemental",
            item = "Elemental Water", qty = 5 } },
        { 6905, { map = "crossroads", monster = "Koalion",
            item = "Shaggy Mane", qty = 1 } },
        { 6906, { map = "mountain", monster = "Giant Scorpion",
            item = "Big Scorpion Tail", qty = 1 } },
    }
    for _, hunt in ipairs(hunts) do
        local ok, err = runQuest(hunt[1], { hunt[2] })
        if not ok then return false, err end
    end

    local ok, err = runQuest(6907, {
        { map = "void", collect = {
            { send = 6453, item = "Find the Void Larva", qty = 1 } } },
    })
    if not ok then return false, err end

    ok, err = runQuest(6908, {
        { map = "void", cell = "r11", pad = "Left",
            monster = "Void Elemental", item = "Void Energy", qty = 8 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6909, {
        { map = "void", collect = {
            { send = 6454, item = "Find Mariel", qty = 1 } } },
    })
    if not ok then return false, err end

    ok, err = runQuest(6910, {
        { map = "void", monster = "Void Bear",
            item = "Intact Void Husk", qty = 1 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6911, {
        { map = "void", monster = "Void Elemental",
            item = "Condensed Void", qty = 6 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6912, {
        { run = function() return Shared.updateChain(904) end },
        { map = "void", monster = "Void Dragon",
            item = "Void Soul", qty = 1 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6913, {
        { map = "mysteriousegg", collect = {
            { send = 6455, item = "Break the Spell", qty = 1 } } },
    })
    if not ok then return false, err end
    if not Shared.waitFor(EGG, 1, { timeout = 10000 }) then
        return false, EGG .. " did not arrive after quest 6913"
    end

    ok, err = runQuest(6914, {})
    if not ok then return false, err end
    if not bot.inventory.owns(PET)
        and not Shared.waitFor(PET, 1, { timeout = 10000 }) then
        return false, PET .. " did not arrive after quest 6914"
    end
    return true
end

local function acquire()
    if bot.inventory.owns(ARMOR) then
        print(LABEL .. ": already owned")
        return true
    end
    local ok, err = hatch()
    if not ok then return false, err end
    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, ARMOR)
    if not bought then
        return false, ARMOR .. " buy failed: " .. tostring(buyErr)
    end
    if bot.inventory.count(PET) > 0 then
        bot.inventory.bankDeposit(PET)
    end
    print(LABEL .. ": acquired")
    return true
end

M.getShadowDragonDefender = acquire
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
