--- name: Wheel of Doom
--- keywords: wheel of doom, doom spin, doom, daily, weekly, battleon, gear of doom, treasure potion

-- Wheel of Doom free spins, ported from CoreDailies.WheelofDoom
-- in refs/skua-scripts: the member daily spin (quest 3075)
-- and the weekly spin (quest 3076, which turns in 3 Gear of
-- Doom) at the Doom NPC. A spin is a turn-in with no hunt:
-- the prize is a roll from the quests' reward pool. Wins
-- land in the bag or on the floor, and new items are banked
-- afterwards so they do not clog the bag, the way Skua banks
-- them. Only the free spins run here; the AdventureCoin
-- spins are not touched.
--
-- Quest fields cross-checked live (minerva-dbg): 3075 is a
-- daily-field quest with a 173-entry roll pool, 3076 turns
-- in Gear of Doom x3 for the same pool. Availability follows
-- the server's completed status, the way the other dailies
-- read it: a spin already used today (or this week) is
-- skipped and logged, not forced.
--
-- Party aware: the spins run through Shared.completeQuest,
-- so online quest-role accounts accept and turn in the same
-- quests alongside the host (the weekly spin only turns in
-- on members already holding 3 Gear of Doom; the rest stay
-- "working" until the party turn-in wait times out and the
-- host proceeds without them). Each run logs its own wins
-- by name and publishes them under a per-account shared
-- key; the host then prints a party summary for every
-- member who reported. Quest-role members spin through the
-- party share without running this script, so their wins
-- are not reported here.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local DAILY_QUEST = 3075
local WEEKLY_QUEST = 3076
local GEAR = "Gear of Doom"
local GEAR_QTY = 3
local POTION = "Treasure Potion"
local SHARED_PREFIX = "wheelofdoom:"

local function total(item)
    bot.inventory.ensureBank()
    return bot.inventory.count(item)
        + bot.inventory.count(item, "bank")
        + bot.inventory.count(item, "house")
end

local function spinLabel(q)
    if q.isCompleted() then return "done" end
    return "available"
end

-- Bag counts by item id, for diffing what a spin paid out.
local function bagCounts()
    local counts = {}
    for _, row in ipairs(engine.inventory.items or {}) do
        if row.item_id and row.item_id > 0 then
            local entry = counts[row.item_id] or { name = row.name, qty = 0 }
            entry.qty = entry.qty + (row.qty or 1)
            counts[row.item_id] = entry
        end
    end
    return counts
end

local function gainedLines(before)
    local lines = {}
    for id, after in pairs(bagCounts()) do
        local was = before[id] and before[id].qty or 0
        if after.qty > was then
            lines[#lines + 1] = tostring(after.name or id)
                .. " x" .. (after.qty - was)
        end
    end
    table.sort(lines)
    return lines
end

local function publish(wins)
    local name = engine.player.name
    if type(name) ~= "string" or name == "" then return end
    pcall(engine.shared.set, SHARED_PREFIX .. name:lower(), {
        account = name,
        daily = wins.daily or {},
        weekly = wins.weekly or {},
    })
end

local function logPartySummary()
    if not bot.isHost() then return end
    local members = bot.party.members()
    if #members < 2 then return end
    bot.wait(2000)
    local me = tostring(engine.player.name):lower()
    for _, member in ipairs(members) do
        if tostring(member):lower() ~= me then
            local record = engine.shared.get(SHARED_PREFIX
                .. tostring(member):lower())
            if type(record) == "table" then
                local function show(label, wins)
                    if type(wins) == "table" and #wins > 0 then
                        print("WheelOfDoom: " .. tostring(member) .. " "
                            .. label .. " spin won: " .. table.concat(wins, ", "))
                    elseif type(wins) == "table" then
                        print("WheelOfDoom: " .. tostring(member) .. " "
                            .. label .. " spin won nothing logged")
                    end
                end
                show("daily", record.daily)
                show("weekly", record.weekly)
            else
                print("WheelOfDoom: " .. tostring(member)
                    .. " reported no result (quest-role members spin "
                    .. "via the party share without running this script)")
            end
        end
    end
end

local function spin(questId, label)
    local before = bagCounts()
    local ok, err = Shared.completeQuest(questId, "battleon", {},
        { register_rewards = true })
    if not ok then
        print("WheelOfDoom: quest " .. questId .. " spin failed: "
            .. tostring(err))
        return {}
    end
    bot.wait(1000)
    bot.drop.pickup()
    local wins = gainedLines(before)
    for _, line in ipairs(wins) do
        print("WheelOfDoom: " .. label .. " spin won " .. line)
    end
    if #wins == 0 then
        print("WheelOfDoom: " .. label .. " spin won nothing logged")
    end
    return wins
end

function M.wheelOfDoom()
    local daily = bot.quest(DAILY_QUEST)
    local weekly = bot.quest(WEEKLY_QUEST)
    daily.ensureKnown()
    weekly.ensureKnown()
    print("WheelOfDoom: Gear of Doom " .. total(GEAR) .. "/" .. GEAR_QTY
        .. " | Treasure Potion " .. total(POTION)
        .. " | daily spin " .. spinLabel(daily)
        .. " | weekly spin " .. spinLabel(weekly))

    local before = {}
    for _, row in ipairs(engine.inventory.items or {}) do
        if row.item_id and row.item_id > 0 then before[row.item_id] = true end
    end

    local wins = { daily = {}, weekly = {} }
    if engine.player.upgraded then
        if daily.isCompleted() then
            print("WheelOfDoom: daily spin already done today")
        else
            wins.daily = spin(DAILY_QUEST, "daily")
        end
    else
        print("WheelOfDoom: daily spin is members only, skipping")
    end

    if total(GEAR) < GEAR_QTY then
        print("WheelOfDoom: weekly spin needs " .. GEAR_QTY .. " "
            .. GEAR .. ", holding " .. total(GEAR) .. ", skipping")
    elseif weekly.isCompleted() then
        print("WheelOfDoom: weekly spin already done this week")
    else
        Shared.ensureBag(GEAR, GEAR_QTY)
        wins.weekly = spin(WEEKLY_QUEST, "weekly")
    end

    publish(wins)
    logPartySummary()

    local banked = {}
    for _, row in ipairs(engine.inventory.items or {}) do
        local id = row.item_id
        if id and id > 0 and not before[id] and not banked[id] then
            banked[id] = true
            bot.inventory.bankDeposit(id)
        end
    end
    return true
end

function M.main()
    return M.wheelOfDoom()
end

if IS_MAIN then
    M.main()
end

return M
