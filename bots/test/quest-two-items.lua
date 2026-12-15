--- name: Quest Party Test (Two Items)
--- keywords: test, party, quest, phase, willow creek

-- Host-side test of a two-item quest-help party phase. Required accounts
-- gather in forest Forest3 and complete quest 27 (Willow Creek): five Hideous
-- Zard Tails from Zardman Grunts and one Chieftain's Head from Boss Zardman.

local IS_MAIN = bot.isMain()

local M = {}

local PHASE = {
    quest = 27,
    map = "forest",
    cell = "Forest3",
    pad = "Left",
    objectives = {
        { monster = "Zardman Grunt", item_id = 32, item = "Hideous Zard Tail", qty = 5 },
        { monster = "Boss Zardman", item_id = 35, item = "Chieftain's Head", qty = 1 },
    },
}

function M.main()
    local members = bot.party.members()
    print("Quest test (two items): " .. #members .. " required: "
        .. table.concat(members, ", "))
    if #members < 2 then
        print("Quest test (two items): no online follow or quest members to wait for")
        return false
    end
    bot.travel(PHASE.map, PHASE.cell, PHASE.pad)
    local ok, err = bot.party.prepare("Willow Creek", "party.quest", {
        args = PHASE,
        timeout = 180000,
    })
    if not ok then
        print("Quest test (two items): failed: " .. tostring(err))
        return false
    end
    print("Quest test (two items): all done")
    return true
end

if IS_MAIN then
    M.main()
end

return M
