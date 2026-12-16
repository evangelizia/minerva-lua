--- name: Dragonslayer Class
--- keywords: dragonslayer, dragon slayer, class, lair, galanoth, wyvern, draconian, red dragon

-- Dragonslayer class unlock, ported from Other/Classes/Dragonslayer.cs. Runs
-- the Galanoth chain in lair: Dragonslayer Veteran (165), Sergeant (166),
-- Captain (167) and Marshal (168), then buys the class from Galanoth's shop
-- (38). Fights with the equipped class; Skua's class rank-up is not ported.

local IS_MAIN = bot.isMain()

local M = {}
local MAP = "lair"
local SHOP = 38
local CLASS = "Dragonslayer"

local Shared = require("lib.shared")

local QUEST_STEPS = {
    { id = 165, item = "Dragonslayer Veteran Medal", qty = 8, monster = "Wyvern" },
    { id = 166, item = "Dragonslayer Sergeant Medal", qty = 8, monster = "Bronze Draconian" },
    { id = 167, item = "Dragonslayer Captain Medal", qty = 8, monster = "Dark Draconian" },
    { id = 168, item = "Dragonslayer Marshal Medal", qty = 1, monster = "Red Dragon" },
}

local function unlockClass()
    for _, step in ipairs(QUEST_STEPS) do
        local ok, err = Shared.completeQuest(step.id, MAP, {
            { item = step.item, qty = step.qty, monster = step.monster },
        }, { wait_chain = true })
        if not ok then
            print("Dragonslayer: quest " .. step.id .. " failed: " .. tostring(err))
            return false
        end
    end
    if not bot.quest(168).isCompleted() then
        print("Dragonslayer: Dragonslayer Marshal did not complete")
        return false
    end
    local called, bought, err = pcall(function()
        return bot.shop(SHOP, MAP):buy(CLASS)
    end)
    if not called then
        print("Dragonslayer: shop " .. SHOP .. " failed: " .. tostring(bought))
        return false
    end
    if not bought then
        print("Dragonslayer: could not buy the class: " .. tostring(err))
        return false
    end
    local spent = 0
    while not bot.inventory.owns(CLASS) and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    if not bot.inventory.owns(CLASS) then
        print("Dragonslayer: the class did not arrive after buying it")
        return false
    end
    return true
end

function M.main()
    if bot.inventory.owns(CLASS) then
        print("Dragonslayer: already owned")
        return true
    end
    if not unlockClass() then
        print("Dragonslayer: not acquired")
        return false
    end
    print("Dragonslayer: acquired")
    return true
end

if IS_MAIN then
    M.main()
end

return M
