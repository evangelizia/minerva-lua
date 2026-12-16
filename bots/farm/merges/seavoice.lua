--- name: SeaVoice Merge Pearls
--- keywords: seavoice, merge, dark elf pearl, water elf pearl, pearl, trenchobserve, midnightzone, farm

-- SeaVoice Merge pearl farm, ported from SeaVoiceMerge.cs. Farms both
-- repeatable pearl quests: Undine's Dredge (9339) at trenchobserve for a Dark
-- Elf Pearl and Sparagmos Andromeda (9302) at midnightzone for a Water Elf
-- Pearl. Both quests sit on the Age of Ruin chain (slot 511), so the story has
-- to be unlocked first. Defaults to a full stack of each: 500 Dark Elf Pearls
-- and 400 Water Elf Pearls. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local DARK_ELF_PEARL = "Dark Elf Pearl"
local WATER_ELF_PEARL = "Water Elf Pearl"

local Shared = require("lib.shared")

local DARK_ELF = {
    item = DARK_ELF_PEARL,
    quest = 9339,
    stack = 500,
    needs = {
        { item = "Noelle's Brooch", qty = 1, map = "trenchobserve", monster = "Lady Noelle" },
        { item = "Green Sea Jelly", qty = 2, map = "trenchobserve", monster = "Sea Spirit" },
        { item = "Elf Adipocere", qty = 1, map = "trenchobserve", monster = "Necro Adipocere" },
    },
}

local WATER_ELF = {
    item = WATER_ELF_PEARL,
    quest = 9302,
    stack = 400,
    needs = {
        { item = "Fleshy Shadows", qty = 8, map = "midnightzone", monster = "Shadow Viscera" },
        { item = "Wraith Memento", qty = 8, map = "midnightzone", monster = "Venerated Wraith" },
        { item = "Memory Card", qty = 1, map = "midnightzone", monster = "Sparagmos" },
    },
}

local function withdrawBanked(item)
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(item, "bank")
    if stored == 0 then return end
    print("SeaVoice Pearls: withdrawing " .. stored .. " " .. item .. " from the bank")
    Shared.withdrawBank(item)
end

local function unlockedQuest(spec)
    local q = bot.quest(spec.quest)
    local known, err = q.ensureKnown()
    if not known then
        print("SeaVoice Pearls: quest " .. spec.quest .. " did not load: " .. tostring(err))
        return nil
    end
    if not q.isUnlocked() then
        print("SeaVoice Pearls: quest " .. spec.quest .. " (" .. tostring(q.data().name)
            .. ") is locked; complete the Age of Ruin story first")
        return nil
    end
    return q
end

local function farmPearl(spec, quant)
    quant = quant or spec.stack
    local item = spec.item
    withdrawBanked(item)
    local have = bot.inventory.count(item)
    if have >= quant then
        print("SeaVoice Pearls: already holding " .. have .. " " .. item
            .. " (target " .. quant .. ")")
        return true
    end
    local q = unlockedQuest(spec)
    if not q then return false end
    bot.drop.add(item)
    for _, need in ipairs(spec.needs) do
        bot.drop.add(need.item)
    end
    print("SeaVoice Pearls: farming " .. item .. " to " .. quant
        .. " (holding " .. have .. ")")
    local stalls = 0
    while bot.inventory.count(item) < quant do
        local accepted, acceptErr = q.accept()
        if not accepted then
            print("SeaVoice Pearls: quest " .. spec.quest .. " did not accept: "
                .. tostring(acceptErr))
            return false
        end
        for _, need in ipairs(spec.needs) do
            local ok, err = Shared.huntWithCheckpoint(need, { timeout = false })
            if not ok then
                print("SeaVoice Pearls: hunt for " .. need.item .. " failed: " .. tostring(err))
                return false
            end
        end
        local before = bot.inventory.count(item)
        local turned, turnErr = q.turnIn()
        if not turned then
            print("SeaVoice Pearls: quest " .. spec.quest .. " turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        if Shared.waitFor(item, before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                print("SeaVoice Pearls: " .. item .. " did not arrive after turn-in, stopping at "
                    .. bot.inventory.count(item) .. "/" .. quant)
                return false
            end
        end
        print("SeaVoice Pearls: " .. item .. " " .. bot.inventory.count(item)
            .. "/" .. quant)
    end
    print("SeaVoice Pearls: " .. item .. " " .. bot.inventory.count(item)
        .. "/" .. quant .. " reached")
    return true
end

function M.darkElfPearl(quant)
    return farmPearl(DARK_ELF, quant)
end

function M.waterElfPearl(quant)
    return farmPearl(WATER_ELF, quant)
end

function M.farm(darkQuant, waterQuant)
    local dark = M.darkElfPearl(darkQuant)
    local water = M.waterElfPearl(waterQuant)
    if dark and water then
        print("SeaVoice Pearls: done")
        return true
    end
    print("SeaVoice Pearls: not complete")
    return false
end

M.main = M.farm

if IS_MAIN then
    M.main()
end

return M
