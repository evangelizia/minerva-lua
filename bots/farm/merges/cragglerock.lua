--- name: CraggleRock Merge
--- keywords: cragglerock, craggle rock, merge, skinwalker, void skinwalker, tribal skinwalker, empowered voidstone, ice diamond, dark bloodstone, butterfly sapphire, understone, rainbow moonstone
--- select[Item]: SkinWalker Warrior, SkinWalker Druid, Void SkinWalker, Void SkinWalker Fiend, SkinWalker's Female Morph, SkinWalker's Male Morph, SkinWalker's Female Horns, SkinWalker's Male Horns, SkinWalker's Void Helm, Void SkinWalker's Horns, Void SkinWalker's Morph, SkinWalker Fiend's Morph, Tribal SkinWalker's Morph, Tribal SkinWalker's Horns, Tribal SkinWalker's Spiked Wrap, Tribal SkinWalker's Wrap, Tribal SkinWalker's Tail, Tribal SkinWalker's Axe, Tribal SkinWalker's Poleaxe, Tribal SkinWalker's Spear, Tribal SkinWalker's Skull Mace, Tribal SkinWalker's Staff
--- input[Quantity]: number, 1

-- CraggleRock merge shop (1819 in cragglerock), a port of
-- Other/MergeShops/CraggleRockMerge.cs. The costs come from the shop row at
-- runtime, the way Skua's StartBuyAllMerge reads them, and each cost is one
-- of the six Cragglerock gems, farmed through its trade quest: Empowered
-- Voidstone off Star of the Sandsea (7277), and Ice Diamond, Dark
-- Bloodstone, Butterfly Sapphire, Understone and Rainbow Moonstone off their
-- Trade quests (7279, 7281, 7287, 7289, 7291). A cost the script has not
-- been taught to farm stops the buy instead of guessing. Fights with the
-- equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local SHOP = 1819
local MAP = "cragglerock"

-- The gems by item id, keyed the way a shop row's turn-in names them. A need
-- with a cell is hunted in that cell; without one the dropper is found by
-- the drop table.
local GEMS = {
    [52567] = { item = "Empowered Voidstone", quest = 7277, needs = {
        { item = "Star of the Sandsea", qty = 1, map = "wanders",
            cell = "r2", pad = "Down", monster = "Kalestri Worshiper" },
    } },
    [52568] = { item = "Ice Diamond", quest = 7279, needs = {
        { item = "Frozen Coal", qty = 10, map = "kingcoal",
            cell = "r1", pad = "Left" },
    } },
    [52569] = { item = "Dark Bloodstone", quest = 7281, needs = {
        { item = "Blood Gem", qty = 10, map = "safiria", monster = "Blood Maggot" },
    } },
    [52578] = { item = "Butterfly Sapphire", quest = 7287, needs = {
        { item = "Butterfly Bloom", qty = 15, map = "bloodtusk",
            monster = "Trollola Plant" },
    } },
    [52579] = { item = "Understone", quest = 7289, updateQuest = 939, needs = {
        { item = "Fluorite Shard", qty = 10, map = "battleunderc",
            cell = "Enter", pad = "Spawn" },
    } },
    [52585] = { item = "Rainbow Moonstone", quest = 7291, needs = {
        { item = "Chip of Diamond", qty = 1, map = "earthstorm", monster = "Diamond Golem" },
        { item = "Chip of Emerald", qty = 1, map = "earthstorm", monster = "Emerald Golem" },
        { item = "Chip of Ruby", qty = 1, map = "earthstorm", monster = "Ruby Golem" },
        { item = "Chip of Sapphire", qty = 1, map = "earthstorm", monster = "Sapphire Golem" },
    } },
}

local GEM_BY_NAME = {}
for _, spec in pairs(GEMS) do
    GEM_BY_NAME[spec.item] = spec
end

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

-- A merge spends from the bag and then the house, and the bank does not
-- count, so banked gems are pulled into the bag before counting.
local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local function withdrawBanked(item)
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(item, "bank")
    if stored == 0 then return end
    print("CraggleRock Merge: withdrawing " .. stored .. " " .. item .. " from the bank")
    Shared.withdrawBank(item)
end

-- Skua sends UpdateQuest(939) before the Understone hunt; the BattleUnder
-- rooms expect that chain point. Only move it forward.
local function updateChain(questId)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        print("CraggleRock Merge: quest " .. questId .. " did not load: " .. tostring(why))
        return false
    end
    local data = q.data()
    if not data or not data.slot or not data.value then
        print("CraggleRock Merge: quest " .. questId .. " has no chain slot")
        return false
    end
    if bot.questValue(data.slot) >= data.value then return true end
    engine.send("updateQuest", data.slot, data.value)
    if not q.waitChain(3000) then
        print("CraggleRock Merge: quest " .. questId .. " chain value did not update")
    end
    return true
end

local function huntNeed(need)
    if need.cell then
        return Shared.huntInCell(need.map, need.cell, need.pad or "Left",
            need.monster, need.item, need.qty)
    end
    return Shared.huntWithCheckpoint({
        map = need.map, monster = need.monster, item = need.item, qty = need.qty,
    }, { timeout = false })
end

local function farmGem(spec, quant)
    withdrawBanked(spec.item)
    local have = owned(spec.item)
    if have >= quant then
        print("CraggleRock Merge: already holding " .. have .. " " .. spec.item
            .. " (target " .. quant .. ")")
        return true
    end
    local q = bot.quest(spec.quest)
    local known, err = q.ensureKnown()
    if not known then
        print("CraggleRock Merge: quest " .. spec.quest .. " did not load: " .. tostring(err))
        return false
    end
    if spec.updateQuest then updateChain(spec.updateQuest) end
    print("CraggleRock Merge: farming " .. spec.item .. " to " .. quant
        .. " (holding " .. have .. ")")
    local stalls = 0
    while owned(spec.item) < quant do
        local accepted, acceptErr = q.accept()
        if not accepted then
            print("CraggleRock Merge: quest " .. spec.quest .. " did not accept: "
                .. tostring(acceptErr))
            return false
        end
        for _, need in ipairs(spec.needs) do
            local ok, huntErr = huntNeed(need)
            if not ok then
                print("CraggleRock Merge: hunt for " .. need.item .. " failed: "
                    .. tostring(huntErr))
                return false
            end
        end
        local before = bot.inventory.count(spec.item)
        local turned, turnErr = q.turnIn()
        if not turned then
            print("CraggleRock Merge: quest " .. spec.quest .. " turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        if Shared.waitFor(spec.item, before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                print("CraggleRock Merge: " .. spec.item .. " did not arrive after turn-in, stopping at "
                    .. owned(spec.item) .. "/" .. quant)
                return false
            end
        end
        print("CraggleRock Merge: " .. spec.item .. " " .. owned(spec.item)
            .. "/" .. quant)
    end
    print("CraggleRock Merge: " .. spec.item .. " " .. owned(spec.item)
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
        print("CraggleRock Merge: shop " .. SHOP .. " failed: " .. tostring(row))
        return false
    end
    if not row then
        print("CraggleRock Merge: no item " .. item .. " in shop " .. SHOP)
        return false
    end
    for _, need in ipairs(row.turnin) do
        local spec = GEMS[need.item_id]
        if not spec then
            print("CraggleRock Merge: don't know how to farm " .. nameFor(need.item_id)
                .. " needed for " .. item .. "; stopping")
            return false
        end
        if not farmGem(spec, (need.qty or 1) * qty) then
            print("CraggleRock Merge: could not farm " .. spec.item .. " for " .. item)
            return false
        end
    end
    return true
end

function M.farmGem(gem, quant)
    local spec = GEM_BY_NAME[tostring(gem)] or GEMS[tonumber(gem)]
    if not spec then return false, "unknown gem: " .. tostring(gem) end
    if not farmGem(spec, quant or 1) then
        return false, "could not farm " .. spec.item
    end
    return true
end

function M.buy(item, qty)
    qty = math.floor(qty or 1)
    if qty < 1 then qty = 1 end
    if qty == 1 and bot.inventory.owns(item) then
        print("CraggleRock Merge: already owned: " .. item)
        return true
    end
    if not farmTurnin(item, qty) then
        print("CraggleRock Merge: not bought: " .. item)
        return false
    end
    local before = bot.inventory.count(item)
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, MAP):merge(item, qty)
    end)
    if not called then
        print("CraggleRock Merge: shop " .. SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("CraggleRock Merge: could not merge " .. item .. ": " .. tostring(err))
        return false
    end
    if not Shared.waitFor(item, before + qty, { timeout = 10000 }) then
        print("CraggleRock Merge: " .. item .. " did not arrive after merging it")
        return false
    end
    print("CraggleRock Merge: bought " .. item)
    return true
end

function M.main(item, qty)
    item = item or tostring(input("Item", "SkinWalker Warrior"))
    if qty == nil then
        qty = math.floor(tonumber(input("Quantity", 1)) or 1)
    end
    print("CraggleRock Merge: buying " .. item .. " x" .. qty)
    local ok = M.buy(item, qty)
    print("CraggleRock Merge: " .. (ok and "done" or "not bought"))
    return ok
end

if IS_MAIN then
    M.main()
end

return M
