--- name: Repeat Quest
--- keywords: basic, repeat, quest, farm, hunt, reward
--- input[Quest IDs]: string, 2089
--- input[Reward]: string, Dark Spirit Orb
--- input[Quantity]: number, 5
--- input[Turn-ins]: number, 0
--- input[Map]: string, maul
--- input[Monster]: string, Auto

-- Repeats quest(s) until the bag holds Quantity of Reward (Turn-ins
-- > 0 also stops after that many turn-ins). Nothing about the hunt is
-- hardcoded: the quests are accepted first, their needs are read live
-- from each quest's turnin rows, and bot.hunt finds whatever drops
-- each need in Map (blank = the current map) by scanning the room's
-- monster drop tables cell by cell. Monster pins one dropper instead
-- of the auto pick. Reward is also the turn-in pick when the quest
-- offers a choice. Quest-gated drops only land while accepted, so
-- accepting happens before any hunt, every round. Needs that are not
-- monster drops in Map (map pickups, shop buys, merges) fail the run
-- with the hunt's own reason instead of spinning.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local LABEL = "RepeatQuest"

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function parseQuestIds(text)
    local ids, seen = {}, {}
    for digits in tostring(text):gmatch("%d+") do
        local id = tonumber(digits)
        if id and not seen[id] then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    return ids
end

local function parseReward(text)
    local trimmed = tostring(text or ""):match("^%s*(.-)%s*$") or ""
    if trimmed == "" then return nil end
    if trimmed:match("^%d+$") then return tonumber(trimmed) end
    return trimmed
end

local function rewardRowMatches(row, reward)
    if type(reward) == "number" then return row.item_id == reward end
    return row.name ~= nil and row.name:lower() == reward:lower()
end

-- The reward rows of one quest, and whether matching Reward is a
-- guaranteed payout (always given or the chosen pick) rather than a
-- roll that only lands sometimes.
local function questRewards(q, reward)
    local data = q.data()
    local kinds = data and data.reward_items or {}
    local rows, guaranteed = {}, false
    for _, kind in ipairs({ "itemsS", "itemsC", "itemsR", "itemsrand" }) do
        for _, row in ipairs(kinds[kind] or {}) do
            rows[#rows + 1] = row
            if rewardRowMatches(row, reward) and kind ~= "itemsR"
                and kind ~= "itemsrand" then
                guaranteed = true
            end
        end
    end
    return rows, guaranteed
end

local function rewardName(reward)
    if type(reward) == "number" then
        return engine.inventory.nameOf(reward) or tostring(reward)
    end
    return reward
end

local function run(ids, reward, quantity, turninCap, map, monster)
    if #ids == 0 then
        return false, "set Quest IDs to one or more quest ids (comma separated)"
    end
    if not reward then return false, "set Reward to a reward item name or id" end
    quantity = math.floor(tonumber(quantity) or 0)
    if quantity < 1 then quantity = 1 end
    turninCap = math.floor(tonumber(turninCap) or 0)
    if turninCap < 0 then turninCap = 0 end
    if map == "" then map = nil end
    if monster == "Auto" or monster == "" then monster = nil end

    local quests, available = {}, {}
    local guaranteed = false
    for _, id in ipairs(ids) do
        local q = bot.quest(id)
        local known, why = q.ensureKnown()
        if not known then
            return false, "quest " .. id .. " did not load: " .. tostring(why)
        end
        local rows, questGuaranteed = questRewards(q, reward)
        for _, row in ipairs(rows) do
            if row.name and row.name ~= "" then available[row.name] = true end
        end
        if questGuaranteed then guaranteed = true end
        quests[#quests + 1] = q
    end
    local rewardFound = false
    for _, q in ipairs(quests) do
        local kinds = q.data().reward_items or {}
        for _, kind in ipairs({ "itemsS", "itemsC", "itemsR", "itemsrand" }) do
            for _, row in ipairs(kinds[kind] or {}) do
                if rewardRowMatches(row, reward) then rewardFound = true end
            end
        end
    end
    if not rewardFound then
        local names = {}
        for name in pairs(available) do names[#names + 1] = name end
        table.sort(names)
        return false, tostring(reward)
            .. " is not a reward of quest(s) " .. table.concat(ids, ", ")
            .. "; available rewards: " .. table.concat(names, ", ")
    end

    local label = rewardName(reward)
    bot.checkpoint()
    bot.drop.add(reward)
    -- A banked reward stack at its cap silently swallows further
    -- grants, so draw banked copies into the bag first.
    Shared.ensureBag(reward, quantity)

    local stallLimit = guaranteed and 3 or 40
    local turnins, dryTurnins = 0, 0
    local lastRewardCount = bot.inventory.count(reward)
    print(LABEL .. ": repeating quest(s) " .. table.concat(ids, ", ")
        .. " for " .. label .. " (" .. lastRewardCount .. "/" .. quantity .. ")")

    while bot.inventory.count(reward) < quantity
        and (turninCap == 0 or turnins < turninCap) do
        local taken, skipped = {}, {}
        for _, q in ipairs(quests) do
            local data = q.data()
            if data.once and q.isCompleted() then
                skipped[#skipped + 1] = "quest " .. q.id .. " is one-time and completed"
            elseif data.field and data.field ~= "" and q.isDailyComplete() then
                skipped[#skipped + 1] = "quest " .. q.id .. " is already done today"
            else
                local accepted, err = Shared.acceptQuest(q.id)
                if accepted and accepted.isAccepted
                    and not accepted.isAccepted() then
                    err = "accept did not stick"
                    accepted = nil
                end
                if accepted then
                    taken[#taken + 1] = accepted
                else
                    skipped[#skipped + 1] = "quest " .. q.id
                        .. " did not accept: " .. tostring(err)
                end
            end
        end
        if #taken == 0 then
            return false, table.concat(skipped, "; ")
        end

        local needs, needOrder = {}, {}
        for _, q in ipairs(taken) do
            Shared.registerRewards(q)
            for _, need in ipairs(q.data().turnin or {}) do
                local entry = needs[need.item]
                if not entry then
                    entry = { item = need.item, qty = 0, quest = q }
                    needs[need.item] = entry
                    needOrder[#needOrder + 1] = entry
                end
                entry.qty = entry.qty + (need.qty or 1)
            end
        end

        for _, need in ipairs(needOrder) do
            Shared.ensureBag(need.item, need.qty)
            if bot.inventory.count(need.item) < need.qty then
                local name = engine.inventory.nameOf(need.item)
                    or tostring(need.item)
                print(LABEL .. ": hunting " .. name .. " x" .. need.qty
                    .. " for quest " .. need.quest.id .. " ("
                    .. bot.inventory.count(need.item) .. "/" .. need.qty .. ")"
                    .. (monster and ", monster " .. monster or ", auto dropper"))
                local hunted, huntErr = bot.hunt(need.item, need.qty, {
                    map = map, monster = monster, quest = need.quest,
                })
                if not hunted then
                    return false, "hunting " .. name .. " for quest "
                        .. need.quest.id .. " failed: " .. tostring(huntErr)
                        .. " (only monster drops in " .. (map or "the current map")
                        .. " can be hunted; pin Monster or set Map)"
                end
            end
        end

        local turned = 0
        for _, q in ipairs(taken) do
            if turninCap > 0 and turnins >= turninCap then break end
            if q.isReady() then
                local choice = q.rewardChoice(reward)
                local ok, err = Shared.turnIn(q, { choice = choice })
                if not ok then
                    return false, "quest " .. q.id .. " turn-in failed: "
                        .. tostring(err)
                end
                turnins = turnins + 1
                turned = turned + 1
            end
        end
        if turned == 0 then
            local problems = {}
            for _, q in ipairs(taken) do
                local problem = q.turnInProblem and q.turnInProblem()
                if problem then
                    problems[#problems + 1] = "quest " .. q.id .. ": " .. problem
                end
            end
            return false, "hunts finished but no quest is ready to turn in"
                .. (#problems > 0 and " (" .. table.concat(problems, "; ") .. ")" or "")
        end

        local now = bot.inventory.count(reward)
        if now > lastRewardCount then
            dryTurnins = 0
            lastRewardCount = now
        else
            dryTurnins = dryTurnins + turned
            if dryTurnins >= stallLimit then
                return false, label .. " did not arrive after turn-ins (stopping at "
                    .. now .. "/" .. quantity .. ")"
            end
        end
        print(LABEL .. ": " .. label .. " " .. now .. "/" .. quantity
            .. ", turn-ins " .. turnins)
    end

    print(LABEL .. ": complete (" .. bot.inventory.count(reward) .. "/"
        .. quantity .. ", turn-ins " .. turnins .. ")")
    return true
end

function M.main()
    local ok, err = run(
        parseQuestIds(input("Quest IDs", "2089")),
        parseReward(input("Reward", "Dark Spirit Orb")),
        input("Quantity", 5),
        input("Turn-ins", 0),
        tostring(input("Map", "maul")),
        tostring(input("Monster", "Auto")))
    if not ok then print(LABEL .. ": " .. tostring(err)) end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
