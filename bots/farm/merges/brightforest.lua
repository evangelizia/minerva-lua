--- name: BrightForest Merge
--- keywords: brightforest, bright forest, merge, shadowflame empress, shadowflame armor scrap
--- select[Item]: ShadowFlame Empress, Shadowed Empress, ShadowFlame Empress Hair, ShadowFlame Empress Hair + Morph, ShadowFlame Empress Locks, ShadowFlame Empress Locks + Morph, ShadowFlame Empress Cape, ShadowCharged Empress Blade, ShadowFlame Empress Blade, ShadowFlame DoomLight, ShadowFlame DoomLight Helm, ShadowFlame DoomLight Cloak, ShadowFlame DoomLight Blade
--- input[Quantity]: number, 1

-- BrightForest merge shop (1911 in brightforest), a port
-- of Other/MergeShops/BrightForestMerge.cs. Costs come
-- from the shop row at runtime through lib.merge. ShadowFlame
-- Armor Scrap turns in quest 7768 (7 scraps per turn-in;
-- the informed items off Shadowflame Scout and ShadowFlame
-- Dragon); Gold Voucher 25k is bought with held gold. Skua runs
-- the Shadows of Chaos storyline first
-- (bots/story/shadows-of-chaos); the scrap farm itself depends
-- on quest 7768 already being unlocked in game and says so
-- when it is not.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local function scrapFarm(item, quant)
    local function owned()
        return bot.inventory.count(item) + bot.inventory.count(item, "house")
    end
    if owned() >= quant then return true end
    bot.drop.add(item)
    while owned() < quant do
        local q, err = Shared.acceptQuest(7768)
        if not q then
            print("BrightForestMerge: quest 7768 did not accept (Shadows "
                .. "of Chaos story needed first): " .. tostring(err))
            return false
        end
        local ok, huntErr = Shared.huntItem("brightforest", {
            monster = "Shadowflame Scout",
            item = 'ShadowFlame Troops "Informed"', qty = 30,
        }, { timeout = false, quest = q })
        if not ok then
            print("BrightForestMerge: hunt informed troops failed: "
                .. tostring(huntErr))
            return false
        end
        ok, huntErr = Shared.huntItem("brightforest", {
            monster = "ShadowFlame Dragon",
            item = 'ShadowFlame Dragon "Informed"', qty = 1,
        }, { timeout = false, quest = q })
        if not ok then
            print("BrightForestMerge: hunt informed dragon failed: "
                .. tostring(huntErr))
            return false
        end
        local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
        if not turned then
            print("BrightForestMerge: quest 7768 turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        q.waitChain()
        bot.wait(250)
    end
    return true
end

local Merge = require("lib.merge").create({
    label = "BrightForest Merge",
    shop = 1911,
    map = "brightforest",
    defaultItem = "ShadowFlame Empress",
    ingredients = {
        ["ShadowFlame Armor Scrap"] = { kind = "farm", farm = scrapFarm },
        ["Gold Voucher 25k"] = { kind = "voucher", size = "25k" },
    },
})

if IS_MAIN then
    Merge.main()
end

return Merge
