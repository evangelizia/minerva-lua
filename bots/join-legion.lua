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
local bankLoaded = false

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

local function ensureBank()
    if bankLoaded then return end
    bankLoaded = true
    bot.inventory.bankLoad()
end

local function bankQty(name)
    return qtyIn(engine.inventory.bank, name)
end

-- Owned the way Skua's CheckInventory reads it: bag, bank, or equipped.
local function owns(item)
    ensureBank()
    local items, bank = engine.inventory.items, engine.inventory.bank
    local wanted = lower(item)
    for _, row in pairs(items) do
        if lower(row.name) == wanted then return true end
    end
    for _, row in pairs(bank) do
        if lower(row.name) == wanted then return true end
    end
    local catalog = engine.inventory.catalog
    for _, row in pairs(engine.inventory.equipped or {}) do
        local held = items[row.item_id] or catalog[row.item_id]
        if held and lower(held.name) == wanted then return true end
    end
    return false
end

local function completedBefore(id)
    local q = bot.quest(id)
    if not q.ensureKnown() then return false end
    if q.status() == "completed" then return true end
    local data = q.data()
    if data and data.slot and data.slot >= 0 then
        return (engine.questSlots()[data.slot] or 0) >= (data.value or 0)
    end
    return false
end

local function acceptQuest(id)
    local ok, err = bot.quest(id).accept()
    if not ok then
        print("Join Legion: quest " .. id .. " did not accept: " .. tostring(err))
    end
    return ok
end

local checkpointArea

local function huntReq(req)
    local ok, err = bot.hunt(req.item, req.qty,
        { map = req.map, monster = req.monster, timeout = req.timeout })
    if not ok then
        print("Join Legion: hunt " .. tostring(req.item) .. " failed: " .. tostring(err))
    end
    local area = engine.player.area
    if area and area ~= checkpointArea then
        checkpointArea = area
        bot.checkpoint()
    end
    return ok
end

local function buyFrom(shopId, map, name)
    if owns(name) then return true end
    local ok, err = bot.shop(shopId, map):buy(name)
    if not ok then
        print("Join Legion: could not buy " .. name .. ": " .. tostring(err))
        return false
    end
    engine.waitUntil(function() return owns(name) end, 5000)
    return owns(name)
end

local function join()
    if completedBefore(793) then return true end
    print("Join Legion: not in the Legion yet, joining")

    if not completedBefore(792) then
        ensureBank()
        local trophies = bagQty("Combat Trophy") + bankQty("Combat Trophy")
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
        if owns("Undead Warrior") then
            local ok, err = pcall(bot.inventory.equip, "Undead Warrior")
            if not ok then
                print("Join Legion: could not equip Undead Warrior: " .. tostring(err))
            end
        end
        if bagQty("Combat Trophy") < 200 then
            bot.inventory.bankWithdraw("Combat Trophy")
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
    if owns("Undead Warrior") then
        local items, catalog = engine.inventory.items, engine.inventory.catalog
        for slot, row in pairs(engine.inventory.equipped or {}) do
            local held = items[row.item_id] or catalog[row.item_id]
            if held and lower(held.name) == "undead warrior" then
                bot.inventory.unequip(slot)
                break
            end
        end
        local opened, oerr = pcall(function() return bot.shop(216, "underworld"):open() end)
        if not opened then
            print("Join Legion: could not open the Undead Champion shop to sell: " .. tostring(oerr))
        end
        local sold, serr = bot.inventory.sell("Undead Warrior", bagQty("Undead Warrior"))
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
