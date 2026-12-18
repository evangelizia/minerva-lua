--- name: Crocriver Merge
--- keywords: crocriver, merge, sphinx sentinel, sobekemsaph, hieroglyph, sandsea
--- select[Item]: Sphinx Sentinel, Sphinx Commander Helm, Sphinx Sentinel Desher Helm, Sphinx Desher Helm and Hair, Sphinx Sentinel Helm and Hair, Sphinx Sentinel Cape and Blades, Desert Black Moon Blade, Desert Black Moon Blades, Criosphinx Sun Sword, Criosphinx Sun Swords, Noble Anubian Overseer, Noble Anubian Overseer Helm, Resting Anubian Skyfall Spear, Noble Anubian Tail and Keys, Noble Anubian Tail, Sandsea Keys of Life, Oasis Storm Armblade, Oasis Storm Armblades, Anubian Skyfall Spear, Pharaoh of Storms, Sandstorm Wings, Sandstorm Sceptre, Enchanted Pharaoh of Storms, Pharaoh Djeba Morph, Enchanted Pharaoh Djeba Morph, Veiled Pharaoh Tebtunis Visage, Pharaoh Tebtunis Visage, Pharaoh Tebtunis Veiled Ponytail, Pharaoh Tebtunis Ponytail, Pharaoh Tebtunis Veiled Locks, Pharaoh Tebtunis Locks, Enchanted Sandstorm Wings, Enchanted Sandstorm Sceptre
--- input[Quantity]: number, 1

-- Crocriver merge shop (2387 in crocriver), a port of
-- Other/MergeShops/CrocriverMerge.cs. Costs come from the
-- shop row at runtime through lib.merge. Sobekemsaph's
-- Hieroglyph and Scale are turn-in rewards of quests 9538
-- (dreampalace) and 9539; the Sentinel pieces drop off
-- Sobekemsaph directly.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")

local function loopQuest(questId, needs)
    return function(item, quant)
        local function owned()
            return bot.inventory.count(item)
                + bot.inventory.count(item, "house")
        end
        if owned() >= quant then return true end
        bot.drop.add(item)
        while owned() < quant do
            local q, err = Shared.acceptQuest(questId)
            if not q then
                print("CrocriverMerge: quest " .. questId
                    .. " did not accept: " .. tostring(err))
                return false
            end
            for _, need in ipairs(needs) do
                local ok, huntErr = Shared.huntItem(need.map, need,
                    { timeout = false, quest = q })
                if not ok then
                    print("CrocriverMerge: hunt " .. need.item
                        .. " failed: " .. tostring(huntErr))
                    return false
                end
            end
            local turned, turnErr = Shared.turnIn(q, {
                register_rewards = true })
            if not turned then
                print("CrocriverMerge: quest " .. questId
                    .. " turn-in failed: " .. tostring(turnErr))
                return false
            end
            q.waitChain()
        end
        return true
    end
end

local Merge = require("lib.merge").create({
    label = "Crocriver Merge",
    shop = 2387,
    map = "crocriver",
    defaultItem = "Sphinx Sentinel",
    ingredients = {
        ["Sobekemsaph's Hieroglyph"] = { kind = "farm",
            farm = loopQuest(9538, {
                { map = "dreampalace", monster = "Golmoth",
                  item = "Hieroglyph Ruby", qty = 1 },
                { map = "dreampalace", monster = "Flaming Harpy",
                  item = "Flame Glyph", qty = 6 },
            }) },
        ["Sobekemsaph's Scale"] = { kind = "farm",
            farm = loopQuest(9539, {
                { map = "crocriver", monster = "Sobekemsaph",
                  item = "Faiyum Reed", qty = 1 },
            }) },
        ["Sphinx Sentinel Helm"] = { map = "crocriver",
            monster = "Sobekemsaph" },
        ["Sheathed Black Moon Blades"] = { map = "crocriver",
            monster = "Sobekemsaph" },
        ["Sphinx Sentinel Cape"] = { map = "crocriver",
            monster = "Sobekemsaph" },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
