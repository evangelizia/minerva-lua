--- name: Brimstone
--- keywords: story, fire island, brimstone, member, chief talmin, kyron

-- Brimstone (member), ported from CoreFireIsland.Brimstone.
-- Quests 4107-4115 in brimstone, ending at Chief Talmin.
-- Member only; Skua runs it as a side branch after Lavarun
-- with no chapter prerequisite.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "Brimstone"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error(LABEL .. ": " .. tostring(err), 0) end
end

local function huntQuest(id, map, steps)
    completeQuest(id, map, steps)
end

-- A single-monster kill quest: the drop comes from the quest's turn-in
-- definition instead of a hardcoded item name.
local function killQuest(id, map, monster)
    local quest = bot.quest(id)
    local known, why = quest.ensureKnown()
    if not known then
        error(LABEL .. ": quest " .. id .. " did not load: " .. tostring(why), 0)
    end
    local data = quest.data()
    local needs = data and data.turnin or {}
    if #needs == 0 then
        error(LABEL .. ": quest " .. id .. " has no turn-in requirements", 0)
    end
    local steps = {}
    for _, need in ipairs(needs) do
        steps[#steps + 1] = {
            monster = monster,
            item = need.item,
            qty = need.qty or 1,
        }
    end
    completeQuest(id, map, steps)
end

local function run()
    if completedBefore(4115) then
        print(LABEL .. ": already complete")
        return true
    end
    if not engine.player.upgraded then
        print(LABEL .. ": member only, skipped")
        return true
    end

    huntQuest(4107, "brimstone", {
        { monster = "Brimstone Marauder", item = "Pieces of Gossip", qty = 3 },
        { monster = "Brimstone Looter", item = "Bits of Hearsay", qty = 3 },
        { monster = "Brimstone Bandit", item = "Overheard Conversations", qty = 3 },
    })
    huntQuest(4108, "brimstone", {
        { monster = "Brimstone Marauder", item = "Cryptic Key", qty = 4 },
        { monster = "Brimstone Looter", item = "Partial Cipher", qty = 2 },
        { monster = "Brimstone Bandit", item = "Reliable(?) Translation", qty = 2 },
    })
    huntQuest(4109, "brimstone", {
        { monster = "Brimstone Marauder", item = "Burned Letter", qty = 1 },
        { monster = "Brimstone Looter", item = "Smudged Letter", qty = 1 },
        { monster = "Brimstone Bandit", item = "Barely Legible Letter", qty = 1 },
    })
    huntQuest(4110, "brimstone", {
        { monster = "Brimstone Marauder", item = "Marauders slain", qty = 3 },
        { monster = "Fyreborn Tiger", item = "Fyreborn Tigers slain", qty = 5 },
        { monster = "Fyresyn", item = "Fyresyn slain", qty = 5 },
        { monster = "Brimstone Looter", item = "Looters slain", qty = 3 },
        { monster = "Brimstone Bandit", item = "Bandits slain", qty = 3 },
    })
    huntQuest(4111, "brimstone", {
        { monster = "Brimstone Bandit", item = "Bags of Mercantile Goods", qty = 3 },
        { monster = "Brimstone Bandit", item = "Boxes of Raw Materials", qty = 3 },
    })
    huntQuest(4112, "brimstone", {
        { monster = "Brimstone Bandit", item = "Talmin's Propoganda", qty = 6 },
        { monster = "Brimstone Bandit", item = "Talmin's Doctrine", qty = 3 },
    })
    huntQuest(4113, "brimstone", {
        { monster = "Fyresyn", item = "Fyresyns Put Down", qty = 5 },
        { monster = "Fyreborn Tiger", item = "Fyreborn Tigers Put Down", qty = 6 },
        { monster = "Pyradon", item = "Pyradons Put Down", qty = 5 },
    })
    huntQuest(4114, "brimstone", {
        { monster = "Brimstone Bandit", item = "Bandit's Ear", qty = 3 },
        { monster = "Brimstone Marauder", item = "Marauder's Finger", qty = 3 },
    })
    killQuest(4115, "brimstone", "Chief Talmin")
    print(LABEL .. ": complete")
    return true
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
