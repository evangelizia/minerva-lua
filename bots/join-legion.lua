--- name: Join Legion
--- keywords: legion, join, dage, undead warrior, undead champion

-- Joining Dage's Legion: quests 789-793 the way CoreLegion.JoinLegion runs
-- them, minus the Bludrut Brawl PvP farm. Quest 792 (Player vs Power) needs
-- 200 Combat Trophy turned in; hold the trophies first and this script does
-- the rest, then sells the Undead Warrior back for its ACs. The Legion
-- Token farm requires this module for its own joining, so the steps live
-- in one place.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local function completedBefore(id)
    return bot.quest(id).isCompleted()
end

local function acceptQuest(id)
    local q, err = Shared.acceptQuest(id)
    if not q then
        print("Join Legion: quest " .. id .. " did not accept: " .. tostring(err))
    end
    return q ~= nil
end

local function huntReq(req)
    local ok, err = Shared.huntWithCheckpoint(req, { timeout = false })
    if not ok then
        print("Join Legion: hunt " .. tostring(req.item) .. " failed: " .. tostring(err))
    end
    return ok
end

local function buyFrom(shopId, map, name)
    local ok, err = Shared.buyIfMissing(shopId, map, name)
    if not ok then
        print("Join Legion: could not buy " .. name .. ": " .. tostring(err))
        return false
    end
    return true
end

local function join()
    if completedBefore(793) then return true end
    print("Join Legion: not in the Legion yet, joining")

    if not completedBefore(792) then
        bot.inventory.ensureBank()
        local trophies = bot.inventory.count("Combat Trophy")
            + bot.inventory.count("Combat Trophy", "bank")
        if trophies < 200 then
            print("Join Legion: quest 792 (Player vs Power) needs 200 Combat Trophy"
                .. " from the Bludrut Brawl PvP farm; you have " .. trophies
                .. ". Farm those first, then run this again.")
            return false
        end
    end

    if not buyFrom(215, "underworld", "Undead Warrior") then return false end

    local function step(id, hunts)
        if completedBefore(id) then return true end
        if not acceptQuest(id) then return false end
        for _, req in ipairs(hunts) do
            if not huntReq(req) then return false end
        end
        local ok, err = bot.quest(id).turnIn()
        if not ok then
            print("Join Legion: quest " .. id .. " turn-in failed: " .. tostring(err))
            return false
        end
        return true
    end

    if not step(789, {
        { item = "Black Knight's Eternal Contract", qty = 1,
          map = "greenguardwest", monster = "Black Knight" },
    }) then return false end

    if not step(790, {
        { item = "Chaos Drow slain", qty = 1, map = "dwarfhold", monster = "Chaos Drow" },
        { item = "Skeletal Soldier slain", qty = 1,
          map = "swordhavenundead", monster = "Skeletal Soldier" },
        { item = "Fishman Soldier slain", qty = 1, map = "pirates", monster = "Fishman Soldier" },
        { item = "Dwakel Soldier slain", qty = 1,
          map = "willowcreek", monster = "Dwakel Soldier" },
    }) then return false end

    if not step(791, {
        { item = "Ravaged Champion Soul", qty = 80,
          map = "battleunderb", monster = "Undead Champion" },
    }) then return false end

    if not completedBefore(792) then
        if bot.inventory.owns("Undead Warrior") then
            local ok, err = pcall(bot.inventory.equip, "Undead Warrior")
            if not ok then
                print("Join Legion: could not equip Undead Warrior: " .. tostring(err))
            end
        end
        if bot.inventory.count("Combat Trophy") < 200 then
            Shared.withdrawBank("Combat Trophy")
        end
        if not acceptQuest(792) then return false end
        local ok, err = bot.quest(792).turnIn()
        if not ok then
            print("Join Legion: quest 792 turn-in failed: " .. tostring(err))
            return false
        end
    end

    if not step(793, {
        { item = "King's Guard Slain", qty = 25,
          map = "prison", monster = "King Alteon's Knight" },
    }) then return false end

    if not buyFrom(216, "underworld", "Undead Champion") then
        print("Join Legion: Undead Champion not bought; the Dreadrock token method needs it")
    end

    -- The armor was only bought to get in; sell it back for the ACs.
    if bot.inventory.owns("Undead Warrior") then
        local items, catalog = engine.inventory.items, engine.inventory.catalog
        for slot, row in pairs(engine.inventory.equipped or {}) do
            local held = items[row.item_id] or catalog[row.item_id]
            if held and tostring(held.name):lower() == "undead warrior" then
                bot.inventory.unequip(slot)
                break
            end
        end
        local opened, oerr = pcall(function() return bot.shop(216, "underworld"):open() end)
        if not opened then
            print("Join Legion: could not open the Undead Champion shop to sell: " .. tostring(oerr))
        end
        local sold, serr = bot.inventory.sell("Undead Warrior",
            bot.inventory.count("Undead Warrior"))
        if sold then
            print("Join Legion: sold the Undead Warrior back")
        else
            print("Join Legion: selling the Undead Warrior back failed: " .. tostring(serr))
        end
    end

    print("Join Legion: joined the Legion")
    return true
end

local function main()
    local done = join()
    print("Join Legion: " .. (done and "you are in the Legion" or "joining did not finish"))
    return done
end

M.join = join
M.main = main

if IS_MAIN then
    main()
end

return M
