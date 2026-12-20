--- name: Battle Under Story
--- keywords: story, battle under, battleunder, battleundera, battleunderb, battleunderc, battleunderd, battleundere, understone

-- Battle Under Story, ported from Story/BattleUnder.cs. Acts A-D are one
-- chain on slot 24 (374-377, 689-692 + 935, 936-939, 2211-2215); act E is a
-- separate chain on slot 242 (5927-5928). Each act gates on its end quest
-- and calls the previous act, so the run resumes from any checkpoint.
-- Turn-in lists are read from the quest data at runtime; map item sends,
-- monster names and (in D) cells come from Skua. Skua's EquipClass(Farm/
-- Solo) swaps are not ported, as in the other story ports: fights use the
-- equipped class. Act D is member-only: it runs only when
-- engine.player.upgraded is true, and skips otherwise.
-- Slot values and turn-ins verified live against the server.

local IS_MAIN = bot.isMain()

local M = {}

local Shared = require("lib.shared")

local LABEL = "Battle Under Story"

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

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error(LABEL .. ": quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error(LABEL .. ": turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error(LABEL .. ": quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function turninNeeds(id)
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
    return needs
end

local function needById(id, itemId)
    for _, need in ipairs(turninNeeds(id)) do
        if need.item == itemId then return need end
    end
    error(LABEL .. ": quest " .. id .. " turn-in has no item " .. itemId, 0)
end

-- A single-monster kill quest: the drops come from the quest's turn-in
-- definition instead of hardcoded item names.
local function killQuest(id, map, monster)
    local steps = {}
    for _, need in ipairs(turninNeeds(id)) do
        steps[#steps + 1] = {
            monster = monster,
            item = need.item,
            qty = need.qty or 1,
        }
    end
    completeQuest(id, map, steps)
end

-- The quest's only turn-in item is handed over by a map pickup.
local function mapItemQuest(id, map, send)
    local needs = turninNeeds(id)
    if #needs ~= 1 then
        error(LABEL .. ": quest " .. id .. " map item quest has "
            .. #needs .. " requirements, expected one", 0)
    end
    completeQuest(id, map, {
        { collect = { { send = send, item = needs[1].item, qty = 1 } } },
    })
end

local function collectStep(send, itemId, qty)
    return { collect = { { send = send, item = itemId, qty = qty or 1 } } }
end

local function battleUnderA()
    if completedBefore(377) then return end

    killQuest(374, "battleundera", "Skeletal Warrior")
    killQuest(375, "battleundera", "Skeletal Warrior")
    killQuest(376, "battleundera", "Bone Terror")
    killQuest(377, "battleundera", "Skeletal Warrior")
end

local function battleUnderB()
    if completedBefore(935) then return end

    battleUnderA()

    killQuest(689, "battleunderb", "Skeleton Warrior")
    killQuest(690, "battleunderb", "Skeleton Warrior")
    killQuest(691, "battleunderb", "Skeleton Warrior")
    killQuest(692, "battleunderb", "Undead Champion")
    mapItemQuest(935, "battleunderb", 253)
end

-- Soul Searching (939) takes one soul from each of the first three acts'
-- bosses, in three different maps, so it cannot run as a single-map quest.
local SOULS = {
    { item = 6704, map = "battleundera", monster = "Bone Terror" },
    { item = 6705, map = "battleunderb", monster = "Undead Champion" },
    { item = 6706, map = "battleunderc", monster = "Crystalized Jellyfish" },
}

local function soulSearching()
    if completedBefore(939) then return end

    local needs = turninNeeds(939)
    if #needs ~= #SOULS then
        error(LABEL .. ": quest 939 has " .. #needs
            .. " requirements, expected " .. #SOULS .. " souls", 0)
    end
    local q = accept(939)
    if not q then return end
    for _, soul in ipairs(SOULS) do
        local need = needById(939, soul.item)
        local ok, err = Shared.huntItem(soul.map, {
            monster = soul.monster,
            item = need.item,
            qty = need.qty or 1,
        }, { quest = q })
        if not ok then
            error(LABEL .. ": quest 939 hunt " .. tostring(soul.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    turnIn(q)
end

local function battleUnderC()
    if completedBefore(939) then return end

    battleUnderB()

    killQuest(936, "battleunderc", "Blue Crystalized Undead")
    killQuest(937, "battleunderc", "Blue Crystalized Undead")
    killQuest(938, "battleunderc", "Crystalized Jellyfish")
    soulSearching()
end

-- Act D's mobs spawn in random sets per room, which breaks map-wide hunts
-- (Skua notes the same), so its hunts stay pinned to Skua's cells.
local function battleUnderD()
    if completedBefore(2215) then return end
    if not engine.player.upgraded then return end

    battleUnderC()

    bot.drop.add("Battle Pickaxe")

    completeQuest(2211, "battleunderd", {
        { cell = "Enter", pad = "Spawn", monster = "Shivering Bones",
            item = needById(2211, 12850).item, qty = needById(2211, 12850).qty },
    })
    completeQuest(2212, "battleunderd", {
        { cell = "r2", pad = "Left", monster = "Icy Banshee",
            item = needById(2212, 12852).item, qty = needById(2212, 12852).qty },
        collectStep(1286, needById(2212, 12851).item, needById(2212, 12851).qty),
    })
    completeQuest(2213, "battleunderd", {
        { cell = "r5", pad = "Left", monster = "Skeletal Warrior",
            item = needById(2213, 12853).item, qty = needById(2213, 12853).qty },
    })
    completeQuest(2214, "battleunderd", {
        { cell = "r5", pad = "Left", monster = "Glacial Horror",
            item = needById(2214, 12855).item, qty = needById(2214, 12855).qty },
        collectStep(1287, needById(2214, 12854).item, needById(2214, 12854).qty),
    })
    mapItemQuest(2215, "battleunderd", 1288)
end

local function battleUnderE()
    if completedBefore(5928) then return end

    completeQuest(5927, "battleundere", {
        collectStep(5362, needById(5927, 40580).item, 1),
        { monster = "Lava Guard",
            item = needById(5927, 40581).item, qty = needById(5927, 40581).qty },
    })
    killQuest(5928, "battleundere", "Hot Mama")
end

-- Skua's Understone() helper, kept out of the storyline run: trade quest
-- 7289 for the Understone reward off any battleunderc monster. The
-- updateChain call fakes slot 24 to the Portal Puzzle value (935) so the
-- battleunderc access gate opens without playing acts A/B; that is the
-- helper's whole point, and it does move the account's chain slot.
function M.understone()
    local quest = bot.quest(7289)
    local known, why = quest.ensureKnown()
    if not known then
        return false, "quest 7289 did not load: " .. tostring(why)
    end
    local q = accept(7289)
    if not q then return true end

    local chained, chainErr = Shared.updateChain(935)
    if not chained then
        return false, "could not open battleunderc: " .. tostring(chainErr)
    end

    local need = turninNeeds(7289)[1]
    local ok, err = Shared.huntItem("battleunderc", {
        cell = "Enter", pad = "Spawn", item = need.item, qty = need.qty or 1,
    }, { quest = q })
    if not ok then
        return false, "Fluorite Shard hunt failed: " .. tostring(err)
    end

    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest 7289 turn-in failed: " .. tostring(turnErr)
    end
    return true
end

local function run()
    battleUnderA()
    battleUnderB()
    battleUnderC()
    battleUnderD()
    battleUnderE()

    print(LABEL .. ": complete")
    return true
end

M.main = run

if IS_MAIN then
    M.main()
end

return M
