--- name: Shadow Merge
--- keywords: shadow merge, shadow, merge, shadowbattleon, doomknight, lance of doom reborn, forbidden doom
--- select[Item]: Fabled Doomknight, Fabled Doomknight Helm, Fabled Doom Blade, Blade of Forbidden Doom, Blades of Forbidden Doom, Condemned Shadow Sword, Condemned Shadow Swords, Staff of Uprising Doom, Doomed Fate Reaper, Lance of Doom Reborn, Spear of Doom Reborn, Enchanted Blade of Forbidden Doom, Enchanted Blades of Forbidden Doom, Enchanted Condemned Shadow Sword, Enchanted Condemned Shadow Swords, Enchanted Staff of Uprising Doom, Enchanted Doomed Fate Reaper, Enchanted Lance of Doom Reborn, Enchanted Spear of Doom Reborn
--- input[Quantity]: number, 1

-- Shadow merge shop (2347 in shadowbattleon), a port of
-- Seasonal/Friday13th/MergeShops/ShadowMerge.cs. Costs come
-- from the shop row at runtime through lib.merge. A Whisper
-- drops in shadowbattleon r7 while quests 9421 and 9422 are
-- registered, as Skua registers both before hunting.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")

local function whisperFarm(item, quant)
    if bot.inventory.count(item) + bot.inventory.count(item, "house")
        >= quant then
        return true
    end
    for _, questId in ipairs({ 9421, 9422 }) do
        local q, err = Shared.acceptQuest(questId)
        if not q then
            print("ShadowMerge: quest " .. questId .. " did not accept: "
                .. tostring(err))
            return false
        end
    end
    bot.drop.add(item)
    local ok, err = Shared.huntInCell("shadowbattleon", "r7", "Left", nil,
        item, quant, { timeout = false })
    if not ok then
        print("ShadowMerge: hunt for " .. item .. " failed: "
            .. tostring(err))
    end
    return ok
end

local Merge = require("lib.merge").create({
    label = "Shadow Merge",
    shop = 2347,
    map = "shadowbattleon",
    defaultItem = "Enchanted Lance of Doom Reborn",
    ingredients = {
        ["A Whisper"] = { kind = "farm", farm = whisperFarm },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
