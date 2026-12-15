--- name: Quest Party Test
--- keywords: test, party, quest, phase, hideous tail

-- Host-side test of a quest-help party phase. Required accounts gather in
-- forest Forest3, accept quest 4 (Hideous Tail), and fight Zardman Grunt
-- until each one has turned in five Hideous Zard Tails. Accounts that already
-- completed the quest stay in the phase as helpers.

local IS_MAIN = bot.isMain()

local M = {}

local PHASE = {
    quest = 4,
    map = "forest",
    cell = "Forest3",
    pad = "Left",
    objectives = {
        { monster = "Zardman Grunt", item_id = 32, item = "Hideous Zard Tail", qty = 5 },
    },
}

function M.main()
    local members = bot.party.members()
    print("Quest test: " .. #members .. " required: " .. table.concat(members, ", "))
    if #members < 2 then
        print("Quest test: no online follow or quest members to wait for")
        return false
    end
    bot.travel(PHASE.map, PHASE.cell, PHASE.pad)
    local ok, err = bot.party.prepare("Hideous Tail", "party.quest", {
        args = PHASE,
        timeout = 180000,
    })
    if not ok then
        print("Quest test: failed: " .. tostring(err))
        return false
    end
    print("Quest test: all done")
    return true
end

if IS_MAIN then
    M.main()
end

return M
