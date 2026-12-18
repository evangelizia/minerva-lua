--- name: AQW Zombies
--- keywords: aqw zombies, doomwood, doomhaven, doomwar, undead assault, story, zombie king alteon, dark sepulchure

-- AQW Zombies, ported from CoreDoomwood.AQWZombies: Tech Fortress
-- first (the last Doomwood Part 3 section, run through part 3's
-- main the way Skua calls TechFortress() there), then quests
-- 2093-2097 in doomhaven, the 2117-2123 chain turn-ins, and
-- 2124-2128 in doomwar ending at Dark Sepulchure. In Skua's
-- CompleteDoomwood order this runs after Parts 1-3, so it is not
-- itself a numbered part. Kill targets are read from each
-- quest's turn-in definition at runtime (the temporary item id
-- and quantity), instead of hardcoding the per-quest temp names.
-- Skua's EquipClass(Farm/Solo) swaps are not ported, as in the
-- other saga ports: fights use the equipped class, so bring a
-- solo-capable one for Zombie King Alteon and Dark Sepulchure.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local DoomwoodPart3 = require("bots.story.doomwood.doomwood-part-3")

local function turninNeed(q)
    local data = q.data()
    if not data or not data.turnin or #data.turnin == 0 then return nil end
    return data.turnin[1]
end

local function killQuest(id, map, monster)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if Shared.chainCompleted(q) then return true end
    local accepted, acceptErr = Shared.acceptQuest(id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. id .. " did not accept: "
                .. tostring(acceptErr)
        end
        return true
    end
    q = accepted
    local need = turninNeed(q)
    if need then
        local ok, err = Shared.huntMonster(map, monster, need.item,
            need.qty or 1, { timeout = false, quest = q })
        if not ok then
            return false, "quest " .. id .. " hunt: " .. tostring(err)
        end
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. id .. " turn-in failed: "
            .. tostring(turnErr)
    end
    return true
end

local function talkToKnights()
    local id = 2096
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if Shared.chainCompleted(q) then return true end
    local accepted, acceptErr = Shared.acceptQuest(id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. id .. " did not accept: "
                .. tostring(acceptErr)
        end
        return true
    end
    q = accepted
    local need = turninNeed(q)
    local ok, err = Shared.collectMapItems("doomhaven", {
        { send = 1174, item = need and need.item,
            qty = need and need.qty or 5 },
    })
    if not ok then
        return false, "quest " .. id .. " collect: " .. tostring(err)
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. id .. " turn-in failed: "
            .. tostring(turnErr)
    end
    return true
end

local function fallenFriends()
    local id = 2126
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. id .. " did not load: " .. tostring(why)
    end
    if Shared.chainCompleted(q) then return true end
    local accepted, acceptErr = Shared.acceptQuest(id, { skip_once = true })
    if not accepted then
        if acceptErr then
            return false, "quest " .. id .. " did not accept: "
                .. tostring(acceptErr)
        end
        return true
    end
    q = accepted
    local need = turninNeed(q)
    local item = need and need.item or "Fallen Friend Defeated"
    local qty = need and need.qty or 4
    local ok, err = Shared.huntInCell("doomwar", "r5", "Left", nil, item,
        qty, { timeout = false, quest = q })
    if not ok then
        return false, "quest " .. id .. " hunt: " .. tostring(err)
    end
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. id .. " turn-in failed: "
            .. tostring(turnErr)
    end
    return true
end

function M.main()
    if Shared.chainCompleted(bot.quest(2128)) then
        print("AQWZombies: already complete")
        return true
    end
    if not DoomwoodPart3.main() then
        print("AQWZombies: Doomwood Part 3 (Tech Fortress) did not complete")
        return false
    end

    local steps = {
        function() return killQuest(2093, "doomhaven", "Skeletal Soldier") end,
        function() return killQuest(2094, "doomhaven", "Skeletal Ice Mage") end,
        function() return killQuest(2095, "doomhaven", "Angry Undead Giant") end,
        talkToKnights,
        function() return killQuest(2097, "doomhaven", "Skeletal Viking") end,
    }
    for _, id in ipairs({ 2117, 2120, 2121, 2122, 2123, 2119 }) do
        steps[#steps + 1] = function() return Class.runQuest(id, {}) end
    end
    steps[#steps + 1] = function()
        return killQuest(2124, "doomwar", "Angry Zombie")
    end
    steps[#steps + 1] = function()
        return killQuest(2125, "doomwar", "Zombie Dragon")
    end
    steps[#steps + 1] = fallenFriends
    steps[#steps + 1] = function()
        return killQuest(2127, "doomwar", "Zombie King Alteon")
    end
    steps[#steps + 1] = function()
        return killQuest(2128, "sepulchure", "Dark Sepulchure")
    end

    for _, step in ipairs(steps) do
        local ok, err = step()
        if not ok then
            print("AQWZombies: " .. tostring(err))
            print("AQWZombies: not complete")
            return false, err
        end
    end

    print("AQWZombies: complete")
    return true
end

M.aqwZombies = M.main

if IS_MAIN then
    M.main()
end

return M
