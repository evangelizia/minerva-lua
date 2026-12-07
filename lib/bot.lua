-- bot.lua: the shared helper layer over engine.*.
-- Loaded before every script from files/scripts/lib/bot.lua.

bot = {}

-- Quests

function bot.getQuests(ids)
    engine.send("getQuests", table.unpack(ids or {}))
end

function bot.getQuests2(ids)
    engine.send("getQuests2", table.unpack(ids or {}))
end

function bot.quest(id)
    local q = { id = id }

    function q.data()
        return engine.quests()[id]
    end

    function q.status()
        local data = q.data()
        return data and data.status
    end

    function q.isAccepted()
        return q.status() == "accepted"
    end

    function q.isUnlocked()
        local data = q.data()
        return data ~= nil and data.slot ~= nil
            and (engine.questSlots()[data.slot] or 0) >= (data.value or 0)
    end

    function q.ensureKnown()
        if q.data() then return end
        bot.getQuests({ id })
        engine.waitUntil(function() return q.data() ~= nil end, 5000)
    end

    function q.accept()
        if q.isAccepted() then return true end
        q.ensureKnown()
        if not q.isUnlocked() then return false end
        engine.send("acceptQuest", id)
        engine.waitUntil(function() return q.isAccepted() end, 5000)
        return true
    end

    function q.turnIn()
        engine.send("tryQuestComplete", id, -1, false, 1, "wvz")
        engine.waitUntil(function() return q.status() == "completed" end, 5000)
        return true
    end

    return q
end

-- Movement

local function sameMap(a, b)
    return a ~= nil and b ~= nil and a:lower() == b:lower()
end

function bot.move(cell, pad)
    engine.send("moveToCell", cell, pad or engine.resolvePad(cell) or "")
    engine.waitUntil(function() return engine.player.cell == cell end, 5000)
end

function bot.travel(map, cell, pad)
    if not sameMap(engine.player.map, map) then
        engine.send("cmd", "tfer", engine.player.name, map, cell or "", pad or "")
        engine.waitUntil(function() return sameMap(engine.player.map, map) end, 20000)
    end
    if cell and engine.player.cell ~= cell then
        bot.move(cell, pad)
    end
end
