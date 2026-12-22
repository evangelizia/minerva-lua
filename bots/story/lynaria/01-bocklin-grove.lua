--- name: Bocklin Grove
--- keywords: story, lynaria, bocklin grove, bocklingrove, victoria alteon

-- Bocklin Grove, ported from CoreLynaria.BocklinGrove.
-- Quests 10230-10239 wander the Bocklin Grove to Death
-- Plays the Fiddle.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local POTION_SHOP = 2467
local POTION_NAME = "Bananach's Last Will"

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("BocklinGrove: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("BocklinGrove: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("BocklinGrove: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("BocklinGrove: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
end

-- Send the room's map items until the accepted quest has every turn-in item;
-- map rooms hand out several quest items or changed counts. Hunts run first.
-- Shared.collectSends publishes the sends and turn-in needs as the party
-- collect plan, so quest accounts collect the same items alongside the host
-- instead of waiting on an item only the host ever sends for.
local function collectForQuest(q, map, sends)
    local data = q.data()
    if not data then return false, "quest data unavailable" end
    local items = {}
    for _, need in ipairs(data.turnin or {}) do
        items[#items + 1] = { item = need.item, qty = need.qty }
    end
    return Shared.collectSends(map, sends, items,
        { timeout = MAP_ITEM_TIMEOUT, pace = MAP_ITEM_PACE })
end

local function mapItemQuest(id, map, sends, hunts)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, need in ipairs(hunts or {}) do
        local ok, err = Shared.huntItem(map, need)
        if not ok then
            error("BocklinGrove: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("BocklinGrove: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end


local function run()
    if completedBefore(10239) then
        print("BocklinGrove: already complete")
        return
    end

    mapItemQuest(10230, "bocklingrove", { 14429 }, {
        { monster = "Wolf", item = "Playfight with Wolves", qty = 12 },
    })
    killQuest(10231, "bocklingrove", {
        { monster = "Spider", item = "Squashed Spider", qty = 12 },
    })
    killQuest(10232, "bocklingrove", {
        { monster = "Sp-Eye", item = "Sp-eye Blinded", qty = 12 },
    })
    mapItemQuest(10233, "bocklingrove", { 14430, 14431 })
    killQuest(10234, "bocklingrove", {
        { monster = "Garde Grif", item = "Grif Wing", qty = 9 },
    })
    killQuest(10235, "bocklingrove", {
        { monster = "Undead Garde", item = "Undead Helm", qty = 9 },
    })
    killQuest(10236, "bocklingrove", {
        { monster = "Garde Wraith", item = "Wraith's Grudge", qty = 12 },
    })
    mapItemQuest(10237, "bocklingrove", { 14432, 14433 })
    killQuest(10238, "bocklingrove", {
        { monster = "Garde Wraith", item = "Wraith's Loyalty", qty = 9 },
        { monster = "Undead Garde", item = "Undead Vaughn", qty = 6 },
    })
    killQuest(10239, "bocklingrove", {
        { monster = "Elder Necromancer", item = "Forsaken Necromancers Defeated", qty = 1 },
    })
    print("BocklinGrove: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
