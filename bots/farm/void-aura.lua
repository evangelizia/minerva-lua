--- name: Smart Void Auras
--- keywords: void aura, void, aura, nsod, smart, farm, essences

-- Smart Void Aura farm: a port of CoreNSOD.VoidAuras and the Smart Void Auras
-- script from the Skua scripts. It picks the best method the account can use:
-- Commanding Shadow Essences (quest 4439) when Sepulchure's DoomKnight Armor
-- (item 14474) is owned, Gathering Unstable Essences (quest 4438) for members,
-- and Retrieve Void Auras (quest 4432) otherwise. The latter two farm Evil
-- reputation to rank 10 first, which their quests require. Skua's optional
-- SDKA farm for the armor is not ported, so the armor is only used when owned.
--
-- The script fights with whatever class is equipped. Every method is exported
-- on the module table, so other scripts can require this file and call one
-- without running main.
--
-- Retrieve Void Auras tops each essence up to the quest's requirement of 20
-- and turns in as soon as the set is complete. Essence already above 20 is
-- left alone and the surplus covers later turn-ins.

local IS_MAIN = bot.isMain()

local M = {}
local DEFAULT_QUANT = 7500
local VOID_AURA = "Void Aura"
local DOOM_KNIGHT_ARMOR = 14474
local EVIL_RANK = 10
local ESSENCE_QTY = 20

local Evil = require("bots.rep.evil")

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

local function auras()
    return bagQty(VOID_AURA)
end

local bankLoaded = false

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
    if type(item) == "number" then
        if items[item] or bank[item] then return true end
        for _, row in pairs(engine.inventory.equipped or {}) do
            if row.item_id == item then return true end
        end
        return false
    end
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

-- The Commanding Shadow Essences quest wants the armor in the bag, so pull it
-- out of the bank when it is stored there.
local function armorInBag()
    ensureBank()
    if engine.inventory.items[DOOM_KNIGHT_ARMOR] then return true end
    for _, row in pairs(engine.inventory.equipped or {}) do
        if row.item_id == DOOM_KNIGHT_ARMOR then return true end
    end
    if not engine.inventory.bank[DOOM_KNIGHT_ARMOR] then return false end
    bot.inventory.bankWithdraw(DOOM_KNIGHT_ARMOR)
    local spent = 0
    while not engine.inventory.items[DOOM_KNIGHT_ARMOR] and spent < 5000 do
        spent = spent + bot.wait(250)
    end
    return engine.inventory.items[DOOM_KNIGHT_ARMOR] ~= nil
end

local function evilRanked()
    if bot.faction("Evil").rank >= EVIL_RANK then return true end
    if not Evil.main(EVIL_RANK) then return false end
    return bot.faction("Evil").rank >= EVIL_RANK
end

-- How many turn-ins the bag covers right now.
local function maxTurnIns(q)
    local data = q.data()
    if not data or not data.turnin then return 0 end
    local times
    for _, need in ipairs(data.turnin) do
        local row = engine.inventory.items[need.item]
        local sets = row and math.floor((row.qty or 0) / need.qty) or 0
        if not times or sets < times then times = sets end
    end
    times = times or 0
    if data.once or data.field ~= nil then times = math.min(times, 1) end
    return times
end

local checkpointArea

local function hunt(label, item, qty, req)
    local ok, err = bot.hunt(item, qty, {
        map = req.map,
        monster = req.monster,
        timeout = req.timeout,
    })
    if not ok then
        print("Void Aura (" .. label .. "): hunt " .. tostring(item) .. " failed: " .. tostring(err))
    end
    local area = engine.player.area
    if area and area ~= checkpointArea then
        checkpointArea = area
        bot.checkpoint()
    end
    return ok
end

local function farmQuest(label, questId, quant, harvest)
    local q = bot.quest(questId)
    local known, why = q.ensureKnown()
    if not known then
        print("Void Aura (" .. label .. "): quest " .. questId .. " did not load: " .. tostring(why))
        return false
    end
    local stalls = 0
    while auras() < quant do
        local accepted, acceptErr = q.accept()
        if not accepted then
            print("Void Aura (" .. label .. "): quest " .. questId .. " did not accept: "
                .. tostring(acceptErr))
            return false
        end
        local harvested, harvestErr = harvest()
        if not harvested then
            print("Void Aura (" .. label .. "): " .. tostring(harvestErr))
            return false
        end
        local times = maxTurnIns(q)
        if times < 1 then
            print("Void Aura (" .. label .. "): quest " .. questId .. " is not ready to turn in")
            return false
        end
        local before = auras()
        local turned, turnErr = q.turnIn(nil, times)
        if not turned then
            print("Void Aura (" .. label .. "): quest " .. questId .. " turn-in failed: "
                .. tostring(turnErr))
            return false
        end
        local spent = 0
        while auras() <= before and spent < 5000 do
            spent = spent + bot.wait(250)
        end
        if auras() <= before then
            stalls = stalls + 1
            if stalls >= 3 then
                print("Void Aura (" .. label .. "): no progress at " .. auras() .. "/" .. quant
                    .. ", giving up")
                return false
            end
        else
            stalls = 0
        end
        print("Void Aura (" .. label .. "): " .. auras() .. "/" .. quant)
    end
    print("Void Aura (" .. label .. "): " .. auras() .. "/" .. quant .. " reached")
    return true
end

local COMMANDING = {
    { item = "Malignant Essence", qty = 3, map = "shadowrealmpast" },
    { item = "Empowered Essence", qty = 50, map = "shadowrealmpast" },
}

local GATHERING = {
    { item = "Mirror Essence", qty = 175, map = "reddeath" },
    { item = "Twisted Essence", qty = 25, map = "neverworldb" },
    { item = "Transposed Essence", qty = 1, map = "doomwar", monster = "Zombie King Alteon" },
}

local RETRIEVE = {
    { item = "Astral Ephemerite Essence", map = "timespace", monster = "Astral Ephemerite" },
    { item = "Chaos Vordred Essence", map = "necrocavern", monster = "Chaos Vordred" },
    { item = "Belrot the Fiend Essence", map = "citadel", monster = "Belrot the Fiend" },
    { item = "Black Knight Essence", map = "greenguardwest", monster = "Black Knight" },
    { item = "Tiger Leech Essence", map = "mudluk", monster = "Tiger Leech" },
    { item = "Carnax Essence", map = "aqlesson", monster = "Carnax" },
    { item = "Dai Tengu Essence", map = "hachiko", monster = "Dai Tengu" },
    { item = "Unending Avatar Essence", map = "timevoid", monster = "Unending Avatar" },
    { item = "Void Dragon Essence", map = "dragonchallenge", monster = "Void Dragon" },
    { item = "Creature Creation Essence", map = "maul", monster = "Creature Creation" },
}

function M.commanding(quant, opts)
    quant = quant or DEFAULT_QUANT
    if auras() >= quant then return true end
    if not armorInBag() then
        print("Void Aura (Commanding Shadow Essences): skipped, "
            .. "Sepulchure's DoomKnight Armor is not owned")
        return false
    end
    print("Void Aura: Commanding Shadow Essences method (quest 4439)")
    bot.drop.add(VOID_AURA)
    return farmQuest("Commanding Shadow Essences", 4439, quant, function()
        for _, req in ipairs(COMMANDING) do
            if not hunt("Commanding Shadow Essences", req.item, req.qty, req) then
                return false, "could not hunt " .. req.item
            end
        end
        return true
    end)
end

function M.gathering(quant, opts)
    quant = quant or DEFAULT_QUANT
    if auras() >= quant then return true end
    if not engine.player.upgraded then
        print("Void Aura (Gathering Unstable Essences): skipped, members only")
        return false
    end
    if not evilRanked() then
        print("Void Aura (Gathering Unstable Essences): Evil reputation did not reach rank "
            .. EVIL_RANK)
        return false
    end
    print("Void Aura: Gathering Unstable Essences method (quest 4438)")
    bot.drop.add(VOID_AURA)
    local drops = {}
    for _, req in ipairs(GATHERING) do drops[#drops + 1] = req.item end
    bot.drop.add(drops)
    return farmQuest("Gathering Unstable Essences", 4438, quant, function()
        for _, req in ipairs(GATHERING) do
            if not hunt("Gathering Unstable Essences", req.item, req.qty, req) then
                return false, "could not hunt " .. req.item
            end
        end
        return true
    end)
end

function M.retrieve(quant, opts)
    quant = quant or DEFAULT_QUANT
    if auras() >= quant then return true end
    if not evilRanked() then
        print("Void Aura (Retrieve Void Auras): Evil reputation did not reach rank " .. EVIL_RANK)
        return false
    end
    print("Void Aura: Retrieve Void Auras method (quest 4432)")
    bot.drop.add(VOID_AURA)
    local drops = {}
    for _, req in ipairs(RETRIEVE) do drops[#drops + 1] = req.item end
    bot.drop.add(drops)
    if not owns("Necromancer") then bot.drop.add("Creature Shard") end
    return farmQuest("Retrieve Void Auras", 4432, quant, function()
        for _, req in ipairs(RETRIEVE) do
            if not hunt("Retrieve Void Auras", req.item, ESSENCE_QTY, req) then
                return false, "could not hunt " .. req.item
            end
        end
        return true
    end)
end

function M.farm(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if auras() >= quant then
        print("Void Aura: already holding " .. auras() .. " (target " .. quant .. ")")
        return true
    end
    ensureBank()
    local stored = bankQty(VOID_AURA)
    if stored > 0 then
        print("Void Aura: withdrawing " .. stored .. " from the bank")
        bot.inventory.bankWithdraw(VOID_AURA)
        local spent = 0
        while bankQty(VOID_AURA) > 0 and spent < 5000 do
            spent = spent + bot.wait(250)
        end
    end
    if auras() >= quant then
        print("Void Aura: already holding " .. auras() .. " (target " .. quant .. ")")
        return true
    end
    print("Void Aura: farming to " .. quant .. " (holding " .. auras() .. ")")
    if owns(DOOM_KNIGHT_ARMOR) then
        M.commanding(quant, opts)
    elseif engine.player.upgraded then
        M.gathering(quant, opts)
    else
        M.retrieve(quant, opts)
    end
    local reached = auras() >= quant
    print("Void Aura: " .. auras() .. "/" .. quant .. (reached and " reached" or " not reached"))
    return reached
end

M.main = M.farm

if IS_MAIN then
    M.main()
end

return M
