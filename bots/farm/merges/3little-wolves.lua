--- name: 3 Little Wolves Merge
--- keywords: 3 little wolves, merge, buyhouse, arcangrove tower house, building material, foundation material, decor material, blueprint
--- select[Item]: Dragonrune House, Dragonrune Hall, Arcangrove Tower House, Tower of Magic House, Falcontower House, Citadel Caverns House, Citadel House, Seraphic Fortress, Hachiko Hotel, Clubhouse
--- input[Quantity]: number, 1

-- 3 Little Wolves merge shop (1729 in buyhouse), a port
-- of Other/MergeShops/3LittleWolvesHousesMerge.cs. Costs
-- come from the shop row at runtime through lib.merge.
-- Building/Foundation/Decor Materials are turn-in rewards
-- (x10 each) of quests 6915-6917; blueprints are bought
-- or hunted per the C# cases.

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
                print("LittleWolvesMerge: quest " .. questId
                    .. " did not accept: " .. tostring(err))
                return false
            end
            for _, need in ipairs(needs) do
                local ok, huntErr = Shared.huntItem(need.map, need,
                    { timeout = false, quest = q })
                if not ok then
                    print("LittleWolvesMerge: hunt " .. need.item
                        .. " failed: " .. tostring(huntErr))
                    return false
                end
            end
            local turned, turnErr = Shared.turnIn(q, {
                register_rewards = true })
            if not turned then
                print("LittleWolvesMerge: quest " .. questId
                    .. " turn-in failed: " .. tostring(turnErr))
                return false
            end
            q.waitChain()
        end
        return true
    end
end

local function buySpec(shopId, map, shopItemId)
    return { kind = "buy", shopId = shopId, map = map, id = shopItemId }
end

local Merge = require("lib.merge").create({
    label = "3 Little Wolves Merge",
    shop = 1729,
    map = "buyhouse",
    defaultItem = "Arcangrove Tower House",
    ingredients = {
        ["Building Material"] = { kind = "farm", farm = loopQuest(6915, {
            { map = "farm", monster = "Treeant",
              item = "Wooden Planks", qty = 5 },
            { map = "bloodtusk", monster = "Rhison",
              item = "Glue", qty = 1 },
            { map = "crashsite", monster = "ProtoSartorium",
              item = "Nails", qty = 10 },
        }) },
        ["Foundation Material"] = { kind = "farm", farm = loopQuest(6916, {
            { map = "river", monster = "Zardman Fisher",
              item = "River Stones", qty = 5 },
            { map = "dwarfprison", monster = "Balboa",
              item = "Boulder", qty = 3 },
            { map = "dragonplane", monster = "Earth Elemental",
              item = "Marble", qty = 1 },
            { map = "gilead", monster = "Fire Elemental",
              item = "Flames", qty = 3 },
        }) },
        ["Decor Material"] = { kind = "farm", farm = loopQuest(6917, {
            { map = "farm", monster = "Scarecrow",
              item = "Fabric", qty = 5 },
            { map = "goose", monster = "Can of Paint",
              item = "Paint", qty = 5 },
            { map = "undergroundlabb", monster = "Window",
              item = "Glass", qty = 5 },
        }) },
        ["Dragonrune Blueprint"] = buySpec(690, "dragonrune", 48758),
        ["Mana Golem's Core"] = { map = "elemental",
            monster = "Mana Golem" },
        ["Arcangrove Blueprint"] = buySpec(214, "arcangrove", 48759),
        ["Falcontower Blueprint"] = { map = "falconreach",
            monster = "Dragon Drakath" },
        ["Citadel Caverns Blueprint"] = { map = "citadel",
            monster = "Belrot the Fiend" },
        ["Citadel Blueprint"] = buySpec(44, "citadel", 48761),
        ["Seraphic Blueprint"] = buySpec(1133, "seraph", 48762),
        ["Hachiko Blueprint"] = buySpec(95, "dragonkoiz", 48763),
        ["Clubhouse Blueprint"] = { map = "clubhouse",
            monster = "Riddlelord's Golem" },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
