--- name: SeaVoice Merge
--- keywords: seavoice merge, seavoice, merge, midnight glaucus sage, midnight glaucus mystic, glaucus sage, bioluminessence, calamity atlanticus trident, glaucus mystic, glaucus companion, voice in the sea
--- select[Item]: Midnight Glaucus Sage, Midnight Glaucus Mystic, Glaucus Sage, Midnight Glaucus Locks, Midnight Glaucus Hair, Midnight Glaucus Visage, Midnight Glaucus Morph, Glaucus Visage, Glaucus Morph, Midnight Glaucus Companion, Abyssal Atlanticus Trident
--- input[Quantity]: number, 1

-- SeaVoice merge shop (2320 in seavoice), a port of
-- Other/MergeShops/SeaVoiceMerge.cs. Costs come from the shop row at
-- runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Dark Elf Pearls (9339), Water Elf Pearls (9302), Water Elf
-- Antlers (9316) and Sundered Tentacles (9269) through their trade quests,
-- and the Voice in the Sea drops: Bioluminessence through Dry Spell (9349,
-- ten Algal Bloom per turn-in) and the Calamity Trident, Glaucus Mystic and
-- Glaucus Companion drops off the boss, fought with Vigil ready the way
-- the Sea Voice story fights it (rules.seavoice, party.vigil), plus the
-- Gold Voucher 25k every Glaucus row turns in (bought with held gold).
-- Glaucus Mystic is keyed by its item id (79153): a never-held turn-in
-- the catalog cannot name would otherwise stop the buy as unknown. A cost the
-- script has not been taught stops the buy instead of guessing. The shop
-- sits past the Voice in the Sea gate, so the Age of Ruin story has to be
-- unlocked first. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

-- Skua's AttackVoiceInTheSea: Vigil ready, quest 9349 registered, then
-- fight the boss in seavoice r2 until the item is held. Bioluminessence
-- only comes from turning 9349 in for ten Algal Bloom; the trident and
-- Glaucus pieces drop off the boss directly.
local function farmVoiceDrop(item, quant)
    Shared.withdrawBank(item)
    local have = owned(item)
    if have >= quant then
        print("SeaVoice Merge: already holding " .. have .. " " .. item
            .. " (target " .. quant .. ")")
        return true
    end
    bot.combat.rules("Voice in the Sea", "rules.seavoice")
    local ready, err = bot.party.prepare("Vigil", "party.vigil", { timeout = 60000 })
    if not ready then
        print("SeaVoice Merge: Vigil preparation failed: " .. tostring(err))
        return false
    end
    bot.drop.add(item)
    bot.drop.add("Algal Bloom")
    local isBio = item == "Bioluminessence"
    local q
    if isBio then
        Shared.withdrawBank("Algal Bloom")
        local accepted, acceptErr = Shared.acceptQuest(9349, { skip_once = true })
        if not accepted then
            print("SeaVoice Merge: quest 9349 did not accept: " .. tostring(acceptErr))
            return false
        end
        q = accepted
    end
    print("SeaVoice Merge: farming " .. item .. " to " .. quant
        .. " (holding " .. have .. ")")
    local ok, huntErr = Shared.huntItem("seavoice", {
        cell = "r2", pad = "Left", monster = "Voice in the Sea",
        item = isBio and "Algal Bloom" or item,
        qty = isBio and quant * 10 or quant,
    }, { timeout = false, quest = q })
    if not ok then
        print("SeaVoice Merge: hunt for " .. item .. " failed: " .. tostring(huntErr))
        return false
    end
    if not isBio then
        print("SeaVoice Merge: " .. item .. " " .. owned(item)
            .. "/" .. quant .. " reached")
        return true
    end
    local turned, turnErr = Shared.turnIn(q, {
        times = quant,
        register_rewards = true,
    })
    if not turned then
        print("SeaVoice Merge: quest 9349 turn-in failed: " .. tostring(turnErr))
        return false
    end
    return owned(item) >= quant
end

local M = require("lib.merge").create({
    label = "SeaVoice Merge",
    shop = 2320,
    map = "seavoice",
    defaultItem = "Midnight Glaucus Sage",
    ingredients = {
        [79048] = { item = "Dark Elf Pearl", kind = "quest", quest = 9339,
            lockedHint = "complete the Age of Ruin story first", needs = {
            { item = "Noelle's Brooch", qty = 1, map = "trenchobserve", monster = "Lady Noelle" },
            { item = "Green Sea Jelly", qty = 2, map = "trenchobserve", monster = "Sea Spirit" },
            { item = "Elf Adipocere", qty = 1, map = "trenchobserve", monster = "Necro Adipocere" },
        } },
        [78651] = { item = "Water Elf Pearl", kind = "quest", quest = 9302,
            lockedHint = "complete the Age of Ruin story first", needs = {
            { item = "Fleshy Shadows", qty = 8, map = "midnightzone", monster = "Shadow Viscera" },
            { item = "Wraith Memento", qty = 8, map = "midnightzone", monster = "Venerated Wraith" },
            { item = "Memory Card", qty = 1, map = "midnightzone", monster = "Sparagmos" },
        } },
        [78835] = { item = "Water Elf Antler", kind = "quest", quest = 9316,
            lockedHint = "complete the Age of Ruin story first", needs = {
            { item = "Ashray Artifacts", qty = 1, map = "abyssalzone", monster = "The Ashray" },
            { item = "Adipocere Antler", qty = 3, map = "abyssalzone", monster = "Necro Adipocere" },
            { item = "Scavenger Foam", qty = 6, map = "abyssalzone", monster = "Foam Scavenger" },
        } },
        [78132] = { item = "Sundered Tentacle", kind = "quest", quest = 9269,
            lockedHint = "complete the Age of Ruin story first", needs = {
            { item = "Leviathan Tentacle", qty = 1, map = "twilightzone", monster = "Leviathan" },
            { item = "Decay Essence", qty = 8, map = "twilightzone", monster = "Decay Spirit" },
            { item = "Tarnished Icicle", qty = 8, map = "twilightzone", monster = "Ice Guardian" },
        } },
        [79181] = { item = "Bioluminessence", kind = "farm", farm = farmVoiceDrop },
        [79153] = { item = "Glaucus Mystic", kind = "farm", farm = farmVoiceDrop },
        [57304] = { item = "Gold Voucher 25k", kind = "voucher", size = "25k" },
        ["Calamity Atlanticus Trident"] = { kind = "farm", farm = farmVoiceDrop },
        ["Glaucus Companion"] = { kind = "farm", farm = farmVoiceDrop },
    },
})

if IS_MAIN then
    M.main()
end

return M
