--- name: Sea Voice
--- keywords: story, age of ruin, sea voice, voice in the sea, vigil

-- Sea Voice, ported from CoreAOR.SeaVoice.
-- Quest 9348 defeats the Voice in the Sea (Vigil prepped, like the
-- seavoice boss script), then 9351 mops up Termina Temple.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local MAP_ITEM_TIMEOUT = 120000
local MAP_ITEM_PACE = 1000

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function accept(id)
    local q, err = Shared.acceptQuest(id, { skip_once = true })
    if not q and err then
        error("SeaVoice: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("SeaVoice: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("SeaVoice: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

-- Send the room's map items until the accepted quest has every turn-in item;
-- map rooms hand out several quest items or changed counts. Hunts run first.
local function collectForQuest(q, map, sends)
    local arrived, joinErr = bot.travel(map)
    if arrived == false then
        return false, "could not join " .. tostring(map) .. ": " .. tostring(joinErr)
    end
    if bot.player.map == nil
        or tostring(bot.player.map):lower() ~= tostring(map):lower() then
        return false, "could not join " .. tostring(map)
    end
    local started = engine.now()
    while not q.isReady() do
        if engine.now() - started >= MAP_ITEM_TIMEOUT then
            return false, "map items did not arrive in " .. tostring(map)
        end
        local problem = q.turnInProblem()
        for _, send in ipairs(sends) do
            if q.isReady() then return true end
            engine.send("getMapItem", send)
            bot.wait(MAP_ITEM_PACE)
            if q.isReady() or q.turnInProblem() ~= problem then break end
        end
    end
    return true
end

local function mapItemQuest(id, map, sends, hunts)
    if completedBefore(id) then return end
    local q = accept(id)
    if not q then return end
    for _, need in ipairs(hunts or {}) do
        local ok, err = Shared.huntItem(map, need)
        if not ok then
            error("SeaVoice: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("SeaVoice: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function run()
    if completedBefore(9351) then
        print("SeaVoice: already complete")
        return
    end

    if not completedBefore(9348) then
        local q = accept(9348)
        if q then
            bot.combat.rules("Voice in the Sea", "rules.seavoice")
            local ready, err = bot.party.prepare("Vigil", "party.vigil",
                { timeout = 60000 })
            if not ready then
                error("SeaVoice: Vigil preparation failed: " .. tostring(err), 0)
            end
            local ok, huntErr = Shared.huntItem("seavoice", {
                cell = "r2", pad = "Left", monster = "Voice in the Sea",
                item = "Voice in the Sea Defeated", qty = 1,
            })
            if not ok then
                error("SeaVoice: Voice in the Sea hunt failed: "
                    .. tostring(huntErr), 0)
            end
            turnIn(q)
        end
    end
    mapItemQuest(9351, "terminatemple", { 12050, 12051 })
    print("SeaVoice: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
