--- name: Void Refuge Merge
--- keywords: void refuge merge, envenomed edge, venomous fang blade, betrayal blade, fiendish remains, carnage, void betrayer
--- select[Item]: Envenomed Edge of Nulgath, Enchanted Carnage Void of Nulgath, Enchanted Evolved Carnage Helm, Enchanted Evolved Carnage Crest, Enchanted Blood Void Spines, Enchanted Blood Void Spikes, Enchanted Bloodletter Katana, Enchanted Bloodletter Katanas, Bone Quaker Betrayal Blade, Bone Quaker Betrayal Blades, Soul Corroding Betrayal Blade, Soul Corroding Betrayal Blades, Visionary Betrayal Blade, Heart Render Betrayal Blade, Heart Render Betrayal Blades, Golden Redeemer Betrayal Blade, Golden Redeemer Betrayal Blades, Poison Drinker Betrayal Blade, Poison Drinker Betrayal Blades, Guillotine Betrayal Blade, Guillotine Betrayal Blades, Fiend Carver Betrayal Blade, Fiend Carver Betrayal Blades, Unstable Betrayal Blade, Unstable Betrayal Blades, Void Betrayal Knight, Void Betrayer Crest, Void Betrayer Guard, Void Betrayer Horns, Void Betrayer Cloak, Void Betrayer Spined Cloak, Void Betrayer Sword, Void Betrayer Swords, Void Betrayer Dagger, Void Betrayer Daggers, Void Betrayer Reaver, Void Betrayer Reavers
--- input[Quantity]: number, 1

-- Void Refuge merge shop (2408 in voidrefuge), ported from
-- Nation/MergeShops/VoidRefugeMerge.cs. Costs come from the
-- shop row at runtime through lib.merge; the Void Refuge story
-- (bots/story/nation/void-refuge) runs first, the way Skua runs
-- its Storyline before the merge. Venomous Fang Blade is the
-- museum treasure-hunt repair (three hunted components, then
-- map item 12571), Betrayal Blades roll off Kiss the Void
-- (3743), and Fiendish Remains turns in quest 9532.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local Totem = require("bots.farm.nation.totem-of-nulgath")
local Assistant = require("bots.farm.nation.the-assistant")
local VoidRefugeStory = require("bots.story.nation.void-refuge")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local storyDone = false
local function prerequisites()
    if storyDone then return true end
    local called, result = pcall(function() return VoidRefugeStory.main() end)
    storyDone = called and result ~= false
    if not storyDone then
        print("VoidRefugeMerge: Void Refuge story did not complete: "
            .. tostring(result))
    end
    return storyDone
end

local function nationFarm(boss)
    return function(item, quant)
        if owned(item) >= quant then return true end
        local ok, err = Supplies.ensureMaterial(item, quant, boss or "Escherion")
        if not ok then return false, err end
        return true
    end
end

local function uni13Farm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = Uni13.farmUni13(quant)
    if not ok then return false, err end
    return true
end

local function totemFarm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = Totem.farm(quant, {})
    if not ok then return false, err end
    return true
end

local function uni23Farm(item, quant)
    if owned(item) >= quant then return true end
    local ok, err = Assistant.spinFor(item, quant, {})
    if not ok then return false, err end
    return true
end

local function buyFarm(shopId, map, itemName)
    return function(item, quant)
        while owned(item) < quant do
            local ok, err = Shared.buyAndWait(shopId, map, itemName,
                quant - owned(item))
            if not ok then return false, err end
        end
        return true
    end
end

local function venomousFangFarm(item, quant)
    bot.drop.add(item)
    while owned(item) < quant do
        local components = {
            { map = "tercessuinotlim", monster = "Ninja Spy",
                item = "Spy's Info", qty = 1 },
            { map = "citadel", monster = "Inquisitor Captain",
                item = "Captain's Info", qty = 1 },
            { map = "lairattack", monster = "Flame Dragon General",
                item = "Broken Fang Blade", qty = 1 },
        }
        for _, need in ipairs(components) do
            local ok, err = Shared.huntItem(need.map, need,
                { timeout = false })
            if not ok then return false, err end
        end
        local ok, err = Shared.collectMapItems("museum", {
            { send = 12571, item = item, qty = quant },
        })
        if not ok then return false, err end
    end
    return true
end

local BETRAYAL_BLADES = {
    "1st Betrayal Blade of Nulgath", "2nd Betrayal Blade of Nulgath",
    "3rd Betrayal Blade of Nulgath", "4th Betrayal Blade of Nulgath",
    "5th Betrayal Blade of Nulgath", "6th Betrayal Blade of Nulgath",
    "7th Betrayal Blade of Nulgath", "8th Betrayal Blade of Nulgath",
}

-- Kiss the Void (3743) rolls one of the eight Betrayal Blades per
-- turn-in (Broken Betrayal Blade x8 + Fragment of Chaos x80).
-- The turn-in also consumes a Tendurrr The Assistant (the
-- quest's hidden accept requirement, ~1% off Dark Makai in
-- tercessuinotlim m2); without it the server refuses the turn-in
-- with "Missing Required Item", so each cycle refarms it first.
local function ensureAssistant()
    if Shared.ensureBag("Tendurrr The Assistant", 1) then return true end
    bot.drop.add("Tendurrr The Assistant")
    -- The hub's monster frames stay locked until the Citadel
    -- portal chain (9540/9541) is done; without it m2 cannot be
    -- entered at all (MoveFrame refuses every move).
    if not Tercessuinotlim.ensureUnlocked() then
        return false, "Tercessuinotlim not unlocked"
    end
    -- The hub spawns in MoveFrame, from which m2 enters only by a
    -- patient moveToCell: the hunt's own 2s walk window expires
    -- while the hub SWF is still loading, and the transfer fallback
    -- then refuses with "already in a room you are already in".
    bot.travel("tercessuinotlim")
    bot.move("m2", "Left", 60000)
    local settle = 0
    while bot.cell() ~= "m2" and settle < 60000 do
        settle = settle + bot.wait(500)
    end
    if bot.cell() ~= "m2" then
        return false, "could not enter tercessuinotlim m2 "
            .. "(stand in m2 and rerun)"
    end
    local ok, err = Shared.huntInCell("tercessuinotlim", "m2", "Left", nil,
        "Tendurrr The Assistant", 1, { timeout = false })
    if not ok then return false, err end
    return Shared.ensureBag("Tendurrr The Assistant", 1)
end

local function betrayalBladeFarm(item, quant)
    bot.drop.add(BETRAYAL_BLADES)
    bot.drop.add({ "Unidentified 10", "Blood Gem of the Archfiend" })
    while owned(item) < quant do
        local q, err = Shared.acceptQuest(3743)
        if not q then
            return false, "quest 3743 did not accept: " .. tostring(err)
        end
        local assistantOk, assistantErr = ensureAssistant()
        if not assistantOk then return false, assistantErr end
        local needs = {
            { map = "blindingsnow", cell = "r17", pad = "Left",
                item = "Fragment of Chaos", qty = 80 },
            { map = "evilwarnul", cell = "r13", pad = "Left",
                monster = "Legion Fenrir",
                item = "Broken Betrayal Blade", qty = 8 },
        }
        for _, need in ipairs(needs) do
            local ok, huntErr = Shared.huntItem(need.map, need,
                { timeout = false, quest = q })
            if not ok then return false, huntErr end
        end
        local turned, turnErr = Shared.turnIn(q, {})
        if not turned then
            return false, "quest 3743 turn-in failed: " .. tostring(turnErr)
        end
        bot.wait(250)
    end
    return true
end

local mats = nationFarm()

local Merge = require("lib.merge").create({
    label = "Void Refuge Merge",
    shop = 2408,
    map = "voidrefuge",
    defaultItem = "Envenomed Edge of Nulgath",
    prerequisites = prerequisites,
    ingredients = {
        ["Venomous Fang Blade"] = { kind = "farm", farm = venomousFangFarm },
        ["Unidentified 13"] = { kind = "farm", farm = uni13Farm },
        ["Unidentified 23"] = { kind = "farm", farm = uni23Farm },
        ["Tainted Gem"] = { kind = "farm", farm = mats },
        ["Dark Crystal Shard"] = { kind = "farm", farm = mats },
        ["Diamond of Nulgath"] = { kind = "farm", farm = mats },
        ["Gem of Nulgath"] = { kind = "farm", farm = mats },
        ["Blood Gem of the Archfiend"] = { kind = "farm", farm = mats },
        ["Voucher of Nulgath (non-mem)"] = { kind = "farm", farm = mats },
        ["Totem of Nulgath"] = { kind = "farm", farm = totemFarm },
        ["Gold Voucher 25k"] = { kind = "voucher", size = "25k" },
        ["Evolved Carnage of Nulgath"] = { kind = "hunt",
            map = "voidrefuge", monster = "Carnage" },
        ["Evolved Carnage Helm"] = { kind = "hunt",
            map = "voidrefuge", monster = "Carnage" },
        ["Evolved Carnage Crest"] = { kind = "hunt",
            map = "voidrefuge", monster = "Carnage" },
        ["Blood Void Spines"] = { kind = "hunt",
            map = "voidrefuge", monster = "Carnage" },
        ["Blood Void Spikes"] = { kind = "hunt",
            map = "voidrefuge", monster = "Carnage" },
        ["Bloodletter Katana"] = { kind = "hunt",
            map = "voidrefuge", monster = "Carnage" },
        ["Bloodletter Katanas"] = { kind = "hunt",
            map = "voidrefuge", monster = "Carnage" },
        ["Enchanted Bloodletter Katana"] = { kind = "hunt",
            map = "voidrefuge", monster = "Carnage" },
        ["Enchanted Bloodletter Katanas"] = { kind = "hunt",
            map = "voidrefuge", monster = "Carnage" },
        ["Fiendish Remains"] = { kind = "quest", quest = 9532,
            needs = {
                { map = "voidrefuge", monster = "Paladin Ascendant",
                    item = "Sussurating Helm", qty = 3 },
                { map = "voidrefuge", monster = "Nation Outrider",
                    item = "Scarred Coin", qty = 8 },
                { map = "voidrefuge", monster = "Carnage",
                    item = "Carnage's Ichor", qty = 1 },
            } },
        ["Unmoulded Fiend Essence"] = { kind = "farm",
            farm = buyFarm(1951, "tercessuinotlim",
                "Unmoulded Fiend Essence") },
        ["1st Betrayal Blade of Nulgath"] = { kind = "farm",
            farm = betrayalBladeFarm },
        ["2nd Betrayal Blade of Nulgath"] = { kind = "farm",
            farm = betrayalBladeFarm },
        ["3rd Betrayal Blade of Nulgath"] = { kind = "farm",
            farm = betrayalBladeFarm },
        ["4th Betrayal Blade of Nulgath"] = { kind = "farm",
            farm = betrayalBladeFarm },
        ["5th Betrayal Blade of Nulgath"] = { kind = "farm",
            farm = betrayalBladeFarm },
        ["6th Betrayal Blade of Nulgath"] = { kind = "farm",
            farm = betrayalBladeFarm },
        ["7th Betrayal Blade of Nulgath"] = { kind = "farm",
            farm = betrayalBladeFarm },
        ["8th Betrayal Blade of Nulgath"] = { kind = "farm",
            farm = betrayalBladeFarm },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
