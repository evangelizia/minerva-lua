--- name: Fort Luma
--- keywords: story, age of ruin, fort luma, fortluma, flame of citrinitas

-- Fort Luma, ported from CoreAOR.FortLuma.
-- Quests 10609-10618 run in fortluma, ending at the Flame of
-- Citrinitas. Fights with the equipped class; Skua's Farm and
-- Solo class swaps are not ported.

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
        error("FortLuma: quest " .. id .. " did not accept: " .. tostring(err), 0)
    end
    return q
end

local function turnIn(q)
    if not q then
        error("FortLuma: turn-in with no accepted quest", 0)
    end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        error("FortLuma: quest " .. q.id .. " turn-in failed: " .. tostring(err), 0)
    end
    q.waitChain()
end

local function completeQuest(id, map, steps)
    local ok, err = Shared.completeQuest(id, map, steps, {
        register_rewards = true,
        wait_chain = true,
    })
    if not ok then error("FortLuma: " .. tostring(err), 0) end
end

local function killQuest(id, map, kills)
    completeQuest(id, map, kills)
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
            error("FortLuma: quest " .. id .. " hunt " .. tostring(need.item)
                .. " failed: " .. tostring(err), 0)
        end
    end
    local ok, err = collectForQuest(q, map, sends)
    if not ok then
        error("FortLuma: quest " .. id .. " " .. tostring(err), 0)
    end
    turnIn(q)
end

local function huntMapId(map, mapId, item, qty)
    bot.travel(map)
    local cell
    for id, row in pairs(engine.placements()) do
        if tonumber(id) == mapId then
            cell = row.cell
            break
        end
    end
    if not cell then
        error("FortLuma: no placement for monster " .. mapId, 0)
    end
    local ok, err = Shared.huntInCell(map, cell, "Left", mapId, item, qty,
        { timeout = false })
    if not ok then
        error("FortLuma: hunt " .. tostring(item) .. " failed: " .. tostring(err), 0)
    end
end

local function run()
    if completedBefore(10618) then
        print("FortLuma: already complete")
        return
    end

    mapItemQuest(10609, "fortluma", { 15542 }, {
        { monster = "Citrinitas Elemental", item = "Citrinitas Shackle", qty = 6 },
    })
    mapItemQuest(10610, "fortluma", { 15543 }, {
        { monster = "Luma Lifeform", item = "Luma Heart", qty = 15 },
    })

    mapItemQuest(10611, "fortluma", { 15544, 15545 })

    killQuest(10612, "fortluma", {
        { monster = "Lightguard Elite", item = "Elite Brand", qty = 12 },
    })

    if not completedBefore(10613) then
        local q = accept(10613)
        if q then
            huntMapId("fortluma", 10, "Astero's Aurum", 1)
            turnIn(q)
        end
    end

    mapItemQuest(10614, "fortluma", { 15546 }, {
        { monster = "Lightguard Elite", item = "Elite Promotion Notice", qty = 6 },
        { monster = "Citrinitas Elemental", item = "Cloudy Citrine", qty = 2 },
    })

    mapItemQuest(10615, "fortluma", { 15547 }, {
        { monster = "Citrinitas Match", item = "Calcified Eyes", qty = 18 },
    })

    killQuest(10616, "fortluma", {
        { monster = "Luma Dragon Twins", item = "Twin Scarves", qty = 1 },
    })

    mapItemQuest(10617, "fortluma", { 15548 }, {
        { item = "Dark Azoth", qty = 6, cell = "r10", pad = "Left" },
    })

    if not completedBefore(10618) then
        print("FortLuma: boss gear suggestion from Skua: Dragon of Time (or any "
            .. "decent HoT class); Class Healer, Helm Healer, Weapon "
            .. "Elysium/Healer, Cape Absolution/Healer")
    end
    killQuest(10618, "fortluma", {
        { monster = "Flame of Citrinitas", item = "Citrinitas Flame Defeated", qty = 1 },
    })

    print("FortLuma: complete")
end

function M.main()
    run()
    return true
end

if IS_MAIN then
    M.main()
end

return M
