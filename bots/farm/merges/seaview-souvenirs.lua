--- name: Seaview Souvenirs Merge
--- keywords: seaview souvenirs, ashray, merge, ashray villager, treasure chest, sur-gion token, kalamari kontamination
--- select[Item]: Ashray Villager, Gold-trimmed Tricorn, Ashray Lass' Locks, Gemme Numari Bandana, Gemme Numari Bandana and Locks, Stingray Leather Sheathed Blade, Seaview Inn Mug, Seaview Inn Mugs, Ashray Pyromancer, Merchant Mariner, Ashray Mariner's Hair, Ashray Mariner's Locks, Mariner's Blazing Parrot Pal, Ashray Mariner's Hook
--- input[Quantity]: number, 1

-- Seaview Souvenirs merge shop (2273 in ashray), a port of
-- Other/MergeShops/SeaviewSouvenirsMerge.cs. Costs come from the shop row
-- at runtime through lib.merge, the way Skua's StartBuyAllMerge reads them.
-- Taught costs: Treasure Chests off any monster in finalbattle r2, and
-- Sur-gion Tokens through Kalamari Kontamination (9235) the Skua way:
-- accept the quest, hunt its three temp items (the same monsters drop
-- Sur-gion Tokens directly), turn in when ready, and pick the token
-- up however it lands (direct drop or turn-in reward). A cost the script
-- has not been taught stops the buy instead of guessing. Runs the Ashray
-- Village story first, like Skua. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local Shared = require("lib.shared")
local AshrayVillage = require("bots.story.age-of-ruin.02-ashray-village")

local TOKEN = "Sur-gion Token"
local TOKEN_NEEDS = {
    { item = "Shark Fin", qty = 7, map = "ashray", cell = "Enter", pad = "Spawn",
        monster = "Kitefin Shark Bait" },
    { item = "Ashray Blood Sample", qty = 7, map = "ashray", cell = "r2", pad = "Left",
        monster = "Ashray Fisherman" },
    { item = "Seafoam Bubbles", qty = 1, map = "ashray", monster = "Seafoam Elemental" },
}

local function prerequisites()
    local ok, err = pcall(function() return AshrayVillage.main() end)
    if not ok then
        print("Seaview Souvenirs Merge: Ashray Village story did not complete: " .. tostring(err))
        return false
    end
    return true
end

local function ownedTokens()
    return bot.inventory.count(TOKEN) + bot.inventory.count(TOKEN, "house")
end

local function surGionToken(item, quant)
    Shared.withdrawBank(item)
    if ownedTokens() >= quant then return true end
    bot.drop.add(item)
    local stalls = 0
    while ownedTokens() < quant do
        local before = bot.inventory.count(item)
        local q, err = Shared.acceptQuest(9235, { skip_once = true })
        if not q then
            return false, "quest 9235 did not accept: " .. tostring(err)
        end
        for _, need in ipairs(TOKEN_NEEDS) do
            if q.status() == "completed" then break end
            local ok, huntErr = Shared.huntItem("ashray", need,
                { timeout = false, quest = q })
            if not ok then return false, huntErr end
        end
        if q.isAccepted() and q.isReady() then
            local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
            if not turned then
                return false, "quest 9235 turn-in failed: " .. tostring(turnErr)
            end
        end
        bot.drop.pickup({ item })
        if Shared.waitFor(item, before + 1, { timeout = 20000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                return false, item .. " did not arrive after quest 9235 cycle"
                    .. " (stopping at " .. ownedTokens() .. "/" .. quant .. ")"
            end
        end
    end
    return true
end

local M = require("lib.merge").create({
    label = "Seaview Souvenirs Merge",
    shop = 2273,
    map = "ashray",
    defaultItem = "Ashray Villager",
    prerequisites = prerequisites,
    ingredients = {
        [8940] = { item = "Treasure Chest", kind = "hunt", map = "finalbattle",
            cell = "r2", pad = "Left" },
        [77882] = { item = TOKEN, kind = "farm", farm = surGionToken },
    },
})

if IS_MAIN then
    M.main()
end

return M
