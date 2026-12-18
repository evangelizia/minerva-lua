--- name: Bonecastle Merge
--- keywords: bonecastle, bone castle, merge, enchanted deathknight, deathknight lord, shadow skull, vaden
--- select[Item]: The Piercer Plate, Face Of The Piercer, Hood Of The Piercer, The Piercer Accoutrements, Axe Of The Piercer, Tomb of The Piercer, The Piercer Tombstone, Vaden's Helm, Enchanted DeathKnight, Enchanted DeathKnight Plate, Enchanted DeathKnight Cape, Enchanted DeathKnight Axe, DeathKnight's Hood, Royal Deathbringer, Royal Deathbringer Cloak, Royal Deathbringer Helm, Royal Deathbringer Sabre, Pile of Bone Skulls, Pile of Silver Skulls, Pile of Golden Skulls, Bone Castle House, DeathKnight Lord
--- input[Quantity]: number, 1

-- Bonecastle merge shop (1242 in bonecastle), a port of
-- Other/MergeShops/BonecastleMerge.cs. Costs come from
-- the shop row at runtime through lib.merge. Bonecastle
-- Amulets and Shadow Skulls are turn-in rewards of quest
-- 4993 (My Final Recipe); the DeathKnight Lord pieces
-- drop off Vaden, and the Silver/Golden DeathKnight Lord
-- armors merge through this shop's own rows. Skua skips
-- the member-only DeathKnight Lord Armor for non-members;
-- the shop buy refuses the same way here.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local RECIPE_NEEDS = {
    { map = "bonecastle", monster = "Green Rat",
      item = "Gamey Rat Meat", qty = 3 },
    { map = "bonecastle", monster = "Undead Waiter",
      item = "Waiter's Notepad", qty = 1 },
    { map = "bonecastle", monster = "Turtle",
      item = "Turtle's Eggs", qty = 6 },
    { map = "bonecastle", monster = "Ghoul",
      item = 'Ghoul "Vinegar"', qty = 6 },
    { map = "bonecastle", monster = "Grateful Undead",
      item = "Spices", qty = 2 },
    { map = "bonecastle", monster = "The Butcher",
      item = "Bag of Bone Flour", qty = 1 },
}

local function recipeFarm(bestStack)
    return function(item, quant)
        if owned(item) >= quant then return true end
        bot.drop.add(item)
        while owned(item) < quant do
            local q, err = Shared.acceptQuest(4993)
            if not q then
                print("BonecastleMerge: quest 4993 did not accept: "
                    .. tostring(err))
                return false
            end
            for _, need in ipairs(RECIPE_NEEDS) do
                local ok, huntErr = Shared.huntItem(need.map, need,
                    { timeout = false, quest = q })
                if not ok then
                    print("BonecastleMerge: hunt " .. need.item
                        .. " failed: " .. tostring(huntErr))
                    return false
                end
            end
            local choice = item
            if bestStack then
                local data = q.data()
                local choices = data and data.reward_items
                    and data.reward_items.itemsC or {}
                local bestQty = 0
                choice = nil
                for _, row in ipairs(choices) do
                    if row.name == item and (row.qty or 1) > bestQty then
                        choice, bestQty = row.item_id, row.qty or 1
                    end
                end
            end
            local turned, turnErr = Shared.turnIn(q, {
                register_rewards = true, choice = choice })
            if not turned then
                print("BonecastleMerge: quest 4993 turn-in failed: "
                    .. tostring(turnErr))
                return false
            end
            q.waitChain()
        end
        return true
    end
end

local LORD_PIECE = { map = "bonecastle", monster = "Vaden" }

local Merge = require("lib.merge").create({
    label = "Bonecastle Merge",
    shop = 1242,
    map = "bonecastle",
    defaultItem = "Enchanted DeathKnight",
    ingredients = {
        ["Bonecastle Token"] = { map = "bonecastlec",
            monster = "Undead Golden Knight" },
        ["Vaden Helm Token"] = { map = "bonecastlec", monster = "Vaden" },
        ["DeathKnight Lord Gauntlets"] = LORD_PIECE,
        ["DeathKnight Lord Greaves"] = LORD_PIECE,
        ["DeathKnight Lord Chest Plate"] = LORD_PIECE,
        ["DeathKnight Lord Hauberk"] = LORD_PIECE,
        ["DeathKnight Lord Boots"] = LORD_PIECE,
        ["Silver DeathKnight Lord"] = { kind = "merge" },
        ["Golden DeathKnight Lord"] = { kind = "merge" },
        ["Bonecastle Amulet"] = { kind = "farm",
            farm = recipeFarm(true) },
        ["Shadow Skull"] = { kind = "farm", farm = recipeFarm(false) },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
