--- name: Tercessuinotlim Unlock
--- keywords: tercessuinotlim, unlock, citadel, beyond the portal, contract with the abyss, death's head, emporium, swindle, nation, oblivion

-- Tercessuinotlim unlock, ported from CoreBots' tercessuinotlim join case and
-- its CompleteCitadelStory helper. Joining tercessuinotlim itself, and with
-- it Swindle's Ripoff Emporium (shop 1951), needs Beyond the Portal (9540)
-- and Contract With the Abyss (9541). The Death's Head hunt for 9540 sits
-- behind the Citadel portal, so the Citadel chain (144-149, 181, 182, slot
-- 15) runs first when it is short.
--
-- M.ensureUnlocked() is exported so Nation scripts that travel to
-- tercessuinotlim or buy from the Emporium can call it instead of assuming
-- the account is already unlocked; M.ensureCitadel() runs only the Citadel
-- chain. Both answer true, or false with the step that stopped them
-- printed.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local CITADEL_FINAL = 182
local PORTAL_QUEST = 9540
local CONTRACT_QUEST = 9541

local CITADEL_QUESTS = {
    { id = 144, item = "Guard's Pauldron", qty = 8, monster = "Inquisitor Guard" },
    { id = 145, item = "Crusader's Gauntlet", qty = 4, monster = "Crusader" },
    { id = 146, item = "Captain's Insignia", qty = 2, monster = "Inquisitor Captain" },
    { id = 147, item = "Witch's Gratitude", qty = 7, monster = "Burning Witch" },
    { id = 148, item = "Mana Vacuum", qty = 10, monster = "Inquisitor Guard" },
    { id = 149, item = "Mana Amplifier", qty = 5, monster = "Inquisitor Guard" },
    { id = 181, item = "Belrot's Head", qty = 1, monster = "Belrot The Fiend" },
    { id = 182, item = "Ring of Evil Intent", qty = 1, monster = "Grand Inquisitor" },
}

local chainCompleted = Shared.chainCompleted

local function completeStep(id, map, steps)
    if chainCompleted(bot.quest(id)) then
        print("Tercessuinotlim: quest " .. id .. " is already completed")
        return true
    end
    local ok, err = Shared.completeQuest(id, map, steps, {
        wait_chain = true, register_rewards = true,
    })
    if not ok then
        -- A turn-in the server accepted still advances the chain slot even
        -- when its reward never lands in the bag (a full bag keeps an
        -- equipment reward like quest 149's Wizard's Staff out). The slot
        -- is the completion that matters here, so count the step done and
        -- carry on down the chain instead of stopping the whole unlock.
        if chainCompleted(bot.quest(id)) then
            print("Tercessuinotlim: quest " .. id
                .. " reward did not arrive (" .. tostring(err)
                .. "), but its chain slot advanced; continuing")
            return true
        end
        return false, err
    end
    if not chainCompleted(bot.quest(id)) then
        return false, "quest " .. id .. " did not advance its chain slot"
    end
    return true
end

function M.ensureCitadel()
    if chainCompleted(bot.quest(CITADEL_FINAL)) then return true end
    print("Tercessuinotlim: completing the Citadel storyline to unlock the portal")
    for _, step in ipairs(CITADEL_QUESTS) do
        local ok, err = completeStep(step.id, "citadel", {
            { item = step.item, qty = step.qty, monster = step.monster },
        })
        if not ok then
            print("Tercessuinotlim: Citadel quest " .. step.id .. " failed: "
                .. tostring(err))
            return false
        end
    end
    if not chainCompleted(bot.quest(CITADEL_FINAL)) then
        print("Tercessuinotlim: Citadel storyline did not complete")
        return false
    end
    print("Tercessuinotlim: Citadel storyline complete")
    return true
end

function M.ensureUnlocked()
    if chainCompleted(bot.quest(CONTRACT_QUEST)) then return true end
    if not M.ensureCitadel() then
        print("Tercessuinotlim: not unlocked")
        return false
    end
    local ok, err = completeStep(PORTAL_QUEST, "citadel", {
        { item = "Death's Head Bested", qty = 1, monster = "Death's Head",
            cell = "m22", pad = "Left" },
    })
    if not ok then
        print("Tercessuinotlim: quest " .. PORTAL_QUEST .. " failed: "
            .. tostring(err))
        print("Tercessuinotlim: not unlocked")
        return false
    end
    ok, err = completeStep(CONTRACT_QUEST, "tercessuinotlim", {})
    if not ok then
        print("Tercessuinotlim: quest " .. CONTRACT_QUEST .. " failed: "
            .. tostring(err))
        print("Tercessuinotlim: not unlocked")
        return false
    end
    if not chainCompleted(bot.quest(CONTRACT_QUEST)) then
        print("Tercessuinotlim: Tercessuinotlim did not unlock")
        return false
    end
    print("Tercessuinotlim: unlocked")
    return true
end

M.main = M.ensureUnlocked

if IS_MAIN then
    M.main()
end

return M
