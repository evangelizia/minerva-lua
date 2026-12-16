--- name: Seraphic War
--- keywords: story, legion, seraphic war, worldsoul, dark token

-- Seraphic War (worldsoul quests 6238-6245), ported from
-- SeraphicWar_Story.SeraphicWar_Questline. Finishing 6245 opens the
-- seraphicwardage Dark Token farm.

local IS_MAIN = bot.isMain()

local M = {}
local COLLECT_TIMEOUT = 30000
local COLLECT_PACE = 1000

local function lower(text)
    return tostring(text or ""):lower()
end

local function qtyIn(list, name)
    local wanted = lower(name)
    local total = 0
    for _, row in pairs(list or {}) do
        if lower(row.name) == wanted then total = total + (row.qty or 1) end
    end
    return total
end

local function bagQty(name)
    return qtyIn(engine.inventory.items, name)
end

local function completedBefore(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return false end
    if q.status() == "completed" then return true end
    local data = q.data()
    if not data or not data.slot or data.slot < 0 then return false end
    return bot.questValue(data.slot) >= (data.value or 0)
end

local function accept(id)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        print("Seraphic War: quest " .. id .. " did not load: " .. tostring(why))
        return nil
    end
    local accepted, err = q.accept()
    if not accepted then
        print("Seraphic War: quest " .. id .. " did not accept: " .. tostring(err))
        return nil
    end
    return q
end

local function huntItems(map, items)
    for _, need in ipairs(items) do
        local ok, err = bot.hunt(need.item, need.qty,
            { map = map, monster = need.monster, timeout = false })
        if not ok then
            print("Seraphic War: hunt " .. tostring(need.item) .. " failed: " .. tostring(err))
            return false
        end
    end
    return true
end

local function collectMapItems(map, needs)
    local arrived = bot.travel(map)
    if arrived == false or lower(engine.player.map or "") ~= lower(map) then
        print("Seraphic War: could not enter " .. map)
        return false
    end
    local spent = 0
    while true do
        local missing = false
        for _, need in ipairs(needs) do
            if bagQty(need.item) < need.qty then
                missing = true
                if spent >= COLLECT_TIMEOUT then
                    print("Seraphic War: map item " .. need.send .. " (" .. need.item
                        .. ") did not arrive")
                    return false
                end
                engine.send("getMapItem", need.send)
                spent = spent + bot.wait(COLLECT_PACE)
            end
        end
        if not missing then return true end
    end
end

local function runQuest(id, map, hunts, mapItems)
    if completedBefore(id) then return true end
    local q = accept(id)
    if not q then return false end
    if mapItems and not collectMapItems(map, mapItems) then return false end
    if hunts and not huntItems(map, hunts) then return false end
    local turned, err = q.turnIn()
    if not turned then
        print("Seraphic War: quest " .. id .. " turn-in failed: " .. tostring(err))
        return false
    end
    return true
end

local function questline()
    if completedBefore(6245) then
        print("Seraphic War: already complete")
        return true
    end
    print("Seraphic War: running quests 6238-6245")
    local steps = {
        { 6238, "worldsoul", {
            { monster = "Dwakel Infiltrator", item = "Dwakel Defeated", qty = 6 },
            { monster = "Dwakel Infiltrator", item = "Void Cortex", qty = 1 },
            { monster = "Dwakel Infiltrator", item = "Paradox Processor", qty = 1 },
            { monster = "Dwakel Infiltrator", item = "Thermal Vent", qty = 1 },
        } },
        { 6239, "worldsoul", {
            { monster = "Divine Water Elemental", item = "Divine Water", qty = 10 },
        } },
        { 6240, "worldsoul", {
            { monster = "Divine Fire Elemental", item = "Divine Fire", qty = 10 },
        } },
        { 6241, "worldsoul", {
            { monster = "Skeletal Squatter", item = "Iron Lightblade", qty = 6 },
        }, {
            { send = 5681, item = "Celestial Shield", qty = 3 },
        } },
        { 6242, "worldsoul", {
            { monster = "Radioactive Hydra", item = "Plutonium Core", qty = 1 },
        } },
        { 6243, "worldsoul", {
            { monster = "Legion Dreadmarch", item = "Legion Soldiers Defeated", qty = 20 },
        }, {
            { send = 5680, item = "Reach the World's Soul", qty = 1 },
        } },
        { 6244, "worldsoul", {
            { monster = "Legion Dreadmarch", item = "Legion Amulets", qty = 3 },
        }, {
            { send = 5682, item = "Barrier Shattered", qty = 1 },
        } },
        { 6245, "worldsoul", {
            { monster = "Core Guardian", item = "Core Guardian Defeated", qty = 1 },
        } },
    }
    for _, step in ipairs(steps) do
        if not runQuest(step[1], step[2], step[3], step[4]) then return false end
    end
    print("Seraphic War: complete")
    return true
end

M.questline = questline
M.main = questline

if IS_MAIN then
    M.main()
end

return M
