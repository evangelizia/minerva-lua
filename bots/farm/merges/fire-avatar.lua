--- name: Fire Avatar Merge
--- keywords: fire avatar, fireavatar, merge, avatar tyndarius, tyndarius, infernal flame pyromancer, fire avatar's favor, favor
--- input[Item]: string, Infernal Flame Pyromancer
--- input[Quantity]: number, 1

-- Fire Avatar merge shop (2038 in fireavatar). There is no merge script for
-- this shop in the Skua scripts, only its ingredient farm
-- (Other/FireAvatarFavorFarm.cs), so the shop's contents are not listed
-- here: the item is a text input, its cost is read from the shop row at
-- runtime, and the one cost the script has been taught is Fire Avatar's
-- Favor, farmed through Avatar's Rage (8244). A different cost stops the
-- buy instead of guessing. Quest 8244 sits at the end of the Tyndarius
-- chain (slot 412), so the story has to be unlocked first. Fights with the
-- equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local SHOP = 2038
local MAP = "fireavatar"
local FAVOR = "Fire Avatar's Favor"
local FAVOR_ID = 62876
local QUEST = 8244

local NEEDS = {
    { item = "Onslaught Defeated", qty = 6, map = "fireavatar", cell = "r4", pad = "Right" },
    { item = "Elemental Defeated", qty = 6, map = "fireavatar", cell = "r6", pad = "Left" },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

-- A merge spends from the bag and then the house, and the bank does not
-- count, so banked Favor is pulled into the bag before counting.
local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function withdrawBanked(item)
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(item, "bank")
    if stored == 0 then return end
    print("Fire Avatar Merge: withdrawing " .. stored .. " " .. item .. " from the bank")
    Shared.withdrawBank(item)
end

local function farmFavor(quant)
    withdrawBanked(FAVOR)
    local have = owned(FAVOR)
    if have >= quant then
        print("Fire Avatar Merge: already holding " .. have .. " " .. FAVOR
            .. " (target " .. quant .. ")")
        return true
    end
    local q = bot.quest(QUEST)
    local known, err = q.ensureKnown()
    if not known then
        print("Fire Avatar Merge: quest " .. QUEST .. " did not load: " .. tostring(err))
        return false
    end
    if not q.isUnlocked() then
        print("Fire Avatar Merge: quest " .. QUEST .. " (" .. tostring(q.data().name)
            .. ") is locked; complete the Tyndarius story first")
        return false
    end
    bot.drop.add(FAVOR)
    print("Fire Avatar Merge: farming " .. FAVOR .. " to " .. quant
        .. " (holding " .. have .. ")")
    local stalls = 0
    while owned(FAVOR) < quant do
        local accepted, acceptErr = q.accept()
        if not accepted then
            print("Fire Avatar Merge: quest " .. QUEST .. " did not accept: "
                .. tostring(acceptErr))
            return false
        end
        for _, need in ipairs(NEEDS) do
            local ok, huntErr = Shared.huntInCell(need.map, need.cell, need.pad,
                nil, need.item, need.qty)
            if not ok then
                print("Fire Avatar Merge: hunt for " .. need.item .. " failed: "
                    .. tostring(huntErr))
                return false
            end
        end
        local before = bot.inventory.count(FAVOR)
        local turned, turnErr = q.turnIn()
        if not turned then
            print("Fire Avatar Merge: quest " .. QUEST .. " turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        if Shared.waitFor(FAVOR, before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                print("Fire Avatar Merge: " .. FAVOR .. " did not arrive after turn-in, stopping at "
                    .. owned(FAVOR) .. "/" .. quant)
                return false
            end
        end
        print("Fire Avatar Merge: " .. FAVOR .. " " .. owned(FAVOR) .. "/" .. quant)
    end
    print("Fire Avatar Merge: " .. FAVOR .. " " .. owned(FAVOR)
        .. "/" .. quant .. " reached")
    return true
end

local function nameFor(itemId)
    local row = engine.inventory.lookup(itemId, "bag")
    return (row and row.name) or ("item " .. itemId)
end

local function farmTurnin(item, qty)
    local shop = bot.shop(SHOP, MAP)
    local called, row = pcall(function()
        shop:open()
        return shop:row(item)
    end)
    if not called then
        print("Fire Avatar Merge: shop " .. SHOP .. " failed: " .. tostring(row))
        return false
    end
    if not row then
        print("Fire Avatar Merge: no item " .. item .. " in shop " .. SHOP)
        return false
    end
    for _, need in ipairs(row.turnin) do
        if need.item_id ~= FAVOR_ID then
            print("Fire Avatar Merge: don't know how to farm " .. nameFor(need.item_id)
                .. " needed for " .. item .. "; stopping")
            return false
        end
        if not farmFavor((need.qty or 1) * qty) then
            print("Fire Avatar Merge: could not farm " .. FAVOR .. " for " .. item)
            return false
        end
    end
    return true
end

function M.farmFavor(quant)
    return farmFavor(quant or 300)
end

function M.buy(item, qty)
    qty = math.floor(qty or 1)
    if qty < 1 then qty = 1 end
    if qty == 1 and bot.inventory.owns(item) then
        print("Fire Avatar Merge: already owned: " .. item)
        return true
    end
    if not farmTurnin(item, qty) then
        print("Fire Avatar Merge: not bought: " .. item)
        return false
    end
    local before = bot.inventory.count(item)
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, MAP):merge(item, qty)
    end)
    if not called then
        print("Fire Avatar Merge: shop " .. SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("Fire Avatar Merge: could not merge " .. item .. ": " .. tostring(err))
        return false
    end
    if not Shared.waitFor(item, before + qty, { timeout = 10000 }) then
        print("Fire Avatar Merge: " .. item .. " did not arrive after merging it")
        return false
    end
    print("Fire Avatar Merge: bought " .. item)
    return true
end

function M.main(item, qty)
    item = item or tostring(input("Item", "Infernal Flame Pyromancer"))
    if qty == nil then
        qty = math.floor(tonumber(input("Quantity", 1)) or 1)
    end
    print("Fire Avatar Merge: buying " .. item .. " x" .. qty)
    local ok = M.buy(item, qty)
    print("Fire Avatar Merge: " .. (ok and "done" or "not bought"))
    return ok
end

if IS_MAIN then
    M.main()
end

return M
