--- name: Bocklin Castle
--- keywords: story, lynaria, bocklin castle, bocklincastle, headless knight

-- Bocklin Castle, ported from CoreLynaria.BocklinCastle.
-- Quests 10243-10252 search Bocklin Castle's ruins for
-- the Headless Knight.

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
        error("BocklinCastle: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("BocklinCastle: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("BocklinCastle: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("BocklinCastle: " .. tostring(err), 0) end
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
            error("BocklinCastle: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("BocklinCastle: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end


local function run()
    if completedBefore(10252) then
        print("BocklinCastle: already complete")
        return
    end

    mapItemQuest(10243, "bocklincastle", { 14446 }, {
        { monster = "Undead Garde", item = "Undead Sigils", qty = 9 },
    })
    killQuest(10244, "bocklincastle", {
        { monster = "Garde Wraith", item = "Wraith's Key", qty = 1 },
    })
    mapItemQuest(10245, "bocklincastle", { 14451, 14447 })
    killQuest(10246, "bocklincastle", {
        { monster = "Undead Garde", item = "Undead Marrow", qty = 6 },
        { monster = "Garde Wraith", item = "Wraith Cleared", qty = 9 },
    })
    killQuest(10247, "bocklincastle", {
        { monster = "Warped Revenant", item = "Warped Key", qty = 1 },
    })
    mapItemQuest(10248, "bocklincastle", { 14448 }, {
        { monster = "Forsaken Necromancer",
          item = "Necromancer's Broken Soul", qty = 1 },
    })
    mapItemQuest(10249, "bocklincastle", { 14449 })
    mapItemQuest(10250, "bocklincastle", { 14450 }, {
        { monster = "Faceless Ritualist", item = "White Hood", qty = 12 },
    })
    killQuest(10251, "bocklincastle", {
        { monster = "Warped Revenant", item = "Warped Condensation", qty = 9 },
        { monster = "Faceless Ritualist", item = "Duke's Crest", qty = 6 },
    })
    killQuest(10252, "bocklincastle", {
        { monster = "Headless Knight", item = "Defeat Headless Knight", qty = 1 },
    })
    print("BocklinCastle: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
