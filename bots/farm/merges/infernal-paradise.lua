--- name: Infernal Paradise Merge
--- keywords: infernal paradise merge, archangel of mysteries, golden crown, infernal token, divine down, champazalith
--- select[Item]: Archangel of Mysteries, Archangel of Mysteries Helm, Archangel of Mysteries Wings, Golden Crown
--- input[Quantity]: number, 1

-- Infernal Paradise merge shop (2561 in infernalparadise), ported
-- from Other/MergeShops/InfernalParadiseMerge.cs. Costs come from
-- the shop rows at runtime through lib.merge; the Infernal
-- Paradise story runs first, the way the Celestial of Mysteries
-- script runs Infernal Dianoia before buying the Archangel of
-- Mysteries set. Penna and Oculus cycle the champazalith quests
-- 9887/9888, Divine Down cycles Wretched Limbo (10082), and
-- Golden Crown (nested same-shop row) hunts the goldenarena set.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")
local InfernalParadiseStory = require("bots.story.queen-of-monsters.15-infernal-paradise")

local function owned(item)
    return bot.inventory.count(item) + bot.inventory.count(item, "house")
end

local storyDone = false
local function prerequisites()
    if storyDone then return true end
    local called, result = pcall(function() return InfernalParadiseStory.main() end)
    storyDone = called and result ~= false
    if not storyDone then
        print("InfernalParadiseMerge: Infernal Paradise story did not complete: "
            .. tostring(result))
    end
    return storyDone
end

-- One trade-quest cycle: accept, hunt every turn-in row from its
-- mapped monster (drop-table hunt when unmapped), turn in, repeat
-- through Shared.cycleQuest until the reward reaches quant.
local function cycleFarm(questId, reward, map, monsters)
    return function(item, quant)
        if owned(item) >= quant then return true end
        bot.drop.add(reward)
        return Shared.cycleQuest(questId, reward, quant, nil, function()
            local q = bot.quest(questId)
            local data = q.data()
            for _, need in ipairs((data and data.turnin) or {}) do
                local name = engine.inventory.nameOf(need.item)
                if not name then
                    return false, "quest " .. questId .. " turn-in item "
                        .. tostring(need.item) .. " has no name"
                end
                local monster = monsters[name]
                local ok, err
                if monster then
                    ok, err = Shared.huntItem(map,
                        { monster = monster, item = name, qty = need.qty },
                        { quest = q, timeout = false })
                else
                    ok, err = bot.hunt(name, need.qty,
                        { map = map, quest = q, timeout = false })
                end
                if not ok then return false, err end
            end
            return true
        end)
    end
end

local pennaFarm = cycleFarm(9887, "Infernalis Penna", "champazalith", {
    ["Maah-na's Wing"] = "Maah-na",
    ["Akh-a's Wing"] = "Akh-a",
})
local oculusFarm = cycleFarm(9888, "Infernalis Oculus", "champazalith", {})
local divineDownFarm = cycleFarm(10082, "Divine Down", "infernalparadise", {
    ["Hybrid Feathers"] = "Akh-a",
    ["Azalith's Horn"] = "Azalith",
    ["Knight's Broken Halo"] = "Infernal Knight",
})

-- Celestial Quintessence drops off every monster in celestialpast
-- r2 (Skua KillMonster "*"), so hunt by drop instead of by name.
local function quintessenceFarm(item, quant)
    bot.drop.add(item)
    while owned(item) < quant do
        local ok, err = bot.hunt(item, quant - owned(item),
            { map = "celestialpast", timeout = false })
        if not ok then return false, err end
    end
    return true
end

local goldenArenaHunt = function(monster)
    return { kind = "hunt", map = "goldenarena", monster = monster }
end

local Merge = require("lib.merge").create({
    label = "Infernal Paradise Merge",
    shop = 2561,
    map = "infernalparadise",
    defaultItem = "Archangel of Mysteries",
    prerequisites = prerequisites,
    ingredients = {
        ["Gold Voucher 100k"] = { kind = "voucher", size = "100k" },
        ["Infernal Token"] = { kind = "hunt", map = "celestialrealm",
            monster = "Fallen Knight" },
        ["Champion Sash"] = { kind = "hunt", map = "celestialarenad",
            monster = "Aranx" },
        ["Celestial Quintessence"] = { kind = "farm", farm = quintessenceFarm },
        ["Infernalis Penna"] = { kind = "farm", farm = pennaFarm },
        ["Infernalis Oculus"] = { kind = "farm", farm = oculusFarm },
        ["Divine Down"] = { kind = "farm", farm = divineDownFarm },
        ["Celestial Seal"] = goldenArenaHunt("Blessed Dragon"),
        ["Golden Scale"] = goldenArenaHunt("Blessed Dragon"),
        ["Golden Scale (1)"] = goldenArenaHunt("Blessed Dragon"),
        ["Golden Scale (2)"] = goldenArenaHunt("Blessed Dragon"),
        ["Golden Badge"] = goldenArenaHunt("Blessed Inquisitor"),
        ["Golden Wing"] = goldenArenaHunt("Blessed Gladius"),
        ["Golden Rune"] = goldenArenaHunt("Blessed Karok"),
        ["Laurel Crown"] = goldenArenaHunt("Queen of Hope"),
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
