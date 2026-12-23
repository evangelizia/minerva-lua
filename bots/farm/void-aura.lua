--- name: Smart Void Auras
--- keywords: void aura, void, aura, nsod, sdka, smart, farm, essences, commanding shadow essences, gathering unstable essences, retrieve void auras, 4439, 4438, 4432
--- select[Get SDKA first]: Yes, No

-- Smart Void Aura farm: a port of CoreNSOD.VoidAuras and the Smart Void Auras
-- script from the Skua scripts. It picks the best method the account can use:
-- Commanding Shadow Essences (quest 4439) when Sepulchure's DoomKnight Armor
-- (item 14474) is owned, Gathering Unstable Essences (quest 4438) for members,
-- and Retrieve Void Auras (quest 4432) otherwise. The latter two farm Evil
-- reputation to rank 10 first, which their quests require.
--
-- Get SDKA first (members only, on by default) farms Sepulchure's DoomKnight
-- Armor through bots/items/boosted/sepulchures-doomknight-armor when it is
-- not owned yet, so the faster Commanding Shadow Essences method opens up;
-- a run the daily metals cap stops capped and resumes the armor next day.
-- Callers that farm Void Aura for another script pass opts.getSDKA.
--
-- The script fights with whatever class is equipped. Every method is exported
-- on the module table, so other scripts can require this file and call one
-- without running main.
--
-- Retrieve Void Auras tops each essence up to the quest's requirement of 20
-- and turns in as soon as the set is complete. Essence already above 20 is
-- left alone and the surplus covers later turn-ins.
--
-- Hunts never time out and harvest/turn-in failures retry after a rest,
-- so a backgrounded host client (frozen SWF: casts and travel fail)
-- pauses the farm instead of ending it; it resumes when the client
-- comes forward. The retry counter bounds genuinely broken setups.

local IS_MAIN = bot.isMain()

local M = {}
local DEFAULT_QUANT = 7500
local VOID_AURA = "Void Aura"
local DOOM_KNIGHT_ARMOR = 14474
local EVIL_RANK = 10
local ESSENCE_QTY = 20
local MAX_TRANSIENT_FAILS = 60

local Evil = require("bots.rep.evil")
local Shared = require("lib.shared")

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function auras()
    return bot.inventory.count(VOID_AURA)
end

local function ensureSDKA()
    if bot.inventory.owns(DOOM_KNIGHT_ARMOR) then return true end
    if not engine.player.upgraded then
        print("Void Aura: skipping SDKA farm, members only")
        return true
    end
    print("Void Aura: farming Sepulchure's DoomKnight Armor first")
    local SDKA = require("bots.items.boosted.sepulchures-doomknight-armor")
    local ok, err, capped = SDKA.getSDKA()
    if not ok then
        return false, "SDKA farm did not finish: " .. tostring(err), capped
    end
    return true
end

-- The Commanding Shadow Essences quest wants the armor in the bag and not
-- equipped, so pull it out of the bank when stored there and unequip it
-- when worn.
local function armorInBag()
    bot.inventory.ensureBank()
    if bot.inventory.count(DOOM_KNIGHT_ARMOR, "equipped") > 0 then
        local ok, err = bot.inventory.unequip(DOOM_KNIGHT_ARMOR)
        if not ok then
            print("Void Aura: could not unequip Sepulchure's DoomKnight Armor: "
                .. tostring(err))
            return false
        end
        local spent = 0
        while bot.inventory.count(DOOM_KNIGHT_ARMOR, "equipped") > 0
            and spent < 5000 do
            spent = spent + bot.wait(100)
        end
    end
    if bot.inventory.count(DOOM_KNIGHT_ARMOR) > 0 then return true end
    if bot.inventory.count(DOOM_KNIGHT_ARMOR, "bank") == 0 then return false end
    Shared.withdrawBank(DOOM_KNIGHT_ARMOR)
    return bot.inventory.count(DOOM_KNIGHT_ARMOR) > 0
end

local function evilRanked()
    if bot.faction("Evil").rank >= EVIL_RANK then return true end
    if not Evil.main(EVIL_RANK) then return false end
    return bot.faction("Evil").rank >= EVIL_RANK
end

local function hunt(label, item, qty, req)
    local have = bot.inventory.count(item)
    if have >= qty then
        print("Void Aura (" .. label .. "): already holding " .. have .. "/" .. qty
            .. " " .. tostring(item) .. ", skipping")
        return true
    end
    -- Hunts never time out: a backgrounded host client's frozen SWF
    -- fails casts and travel for as long as it stays backgrounded, and
    -- a timed-out hunt would end the farm instead of pausing it.
    local ok, err = Shared.huntWithCheckpoint({
        item = item,
        qty = qty,
        map = req.map,
        monster = req.monster,
        timeout = false,
    })
    if not ok then
        print("Void Aura (" .. label .. "): hunt " .. tostring(item) .. " failed: " .. tostring(err))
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
    local fails = 0
    while auras() < quant do
        local accepted, acceptErr = q.accept()
        if not accepted then
            print("Void Aura (" .. label .. "): quest " .. questId .. " did not accept: "
                .. tostring(acceptErr))
            return false
        end
        local harvested, harvestErr = harvest()
        local times = harvested and q.maxTurnIns() or 0
        if not harvested or times < 1 then
            -- A backgrounded host client fails hunts while its SWF is
            -- frozen; that is a pause, not a dead farm, so rest and
            -- harvest again instead of ending the run.
            local why = harvestErr and tostring(harvestErr)
                or ("quest " .. questId .. " is not ready to turn in")
            fails = fails + 1
            if fails >= MAX_TRANSIENT_FAILS then
                print("Void Aura (" .. label .. "): " .. why
                    .. ", giving up after " .. fails .. " failed cycles")
                return false
            end
            print("Void Aura (" .. label .. "): " .. why .. ", retrying")
            bot.wait(5000)
        else
            local before = auras()
            local turned, turnErr = q.turnIn(nil, times)
            -- A lost reply (no answer after hundreds of clean turn-ins) is
            -- not a refusal: resend only while nothing was consumed (quest
            -- still accepted, items still in the bag). If the aura count
            -- already rose, the server processed it and the reply was lost.
            local attempts = 0
            while not turned and auras() <= before and attempts < 3 do
                attempts = attempts + 1
                if not q.isAccepted() or not q.isReady(times) then break end
                print("Void Aura (" .. label .. "): quest " .. questId
                    .. " turn-in got no answer, retrying")
                bot.wait(1250)
                turned, turnErr = q.turnIn(nil, times)
            end
            if not turned and auras() <= before then
                fails = fails + 1
                if fails >= MAX_TRANSIENT_FAILS then
                    print("Void Aura (" .. label .. "): quest " .. questId
                        .. " turn-in failed: " .. tostring(turnErr)
                        .. ", giving up after " .. fails .. " failed cycles")
                    return false
                end
                print("Void Aura (" .. label .. "): quest " .. questId
                    .. " turn-in failed: " .. tostring(turnErr) .. ", retrying")
                bot.wait(5000)
            else
                fails = 0
                if not Shared.waitFor(VOID_AURA, before + 1, { timeout = 5000 }) then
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
        end
    end
    print("Void Aura (" .. label .. "): " .. auras() .. "/" .. quant .. " reached")
    return true
end

-- Skua pins Malignant Essence to Shadow Lord's MonMapID in shadowrealmpast
-- and kills Empowered Essence off the wildcard wave in Enter. Both hunts
-- bypass the room drop scan, which does not carry the hunt to the boss.
local MALIGNANT_BOSS = 11

local function huntMalignant(quant)
    local have = bot.inventory.count("Malignant Essence")
    if have >= quant then
        print("Void Aura (Commanding Shadow Essences): already holding "
            .. have .. "/" .. quant .. " Malignant Essence, skipping")
        return true
    end
    local arrived, joinErr = bot.travel("shadowrealmpast")
    if arrived == false then
        return false, "could not join shadowrealmpast: " .. tostring(joinErr)
    end
    local opts = { timeout = false, quest = bot.quest(4439) }
    local cell = Shared.monsterCell(MALIGNANT_BOSS)
    if cell then
        return Shared.huntInCell("shadowrealmpast", cell, nil, MALIGNANT_BOSS,
            "Malignant Essence", quant, opts)
    end
    return Shared.huntMonster("shadowrealmpast", "Shadow Lord",
        "Malignant Essence", quant, opts)
end

local function huntEmpowered(quant)
    local have = bot.inventory.count("Empowered Essence")
    if have >= quant then
        print("Void Aura (Commanding Shadow Essences): already holding "
            .. have .. "/" .. quant .. " Empowered Essence, skipping")
        return true
    end
    return Shared.huntInCell("shadowrealmpast", "Enter", "Spawn", nil,
        "Empowered Essence", quant,
        { timeout = false, quest = bot.quest(4439) })
end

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
        local ok, err = huntMalignant(3)
        if not ok then
            return false, "could not hunt Malignant Essence: " .. tostring(err)
        end
        ok, err = huntEmpowered(50)
        if not ok then
            return false, "could not hunt Empowered Essence: " .. tostring(err)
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
    if not bot.inventory.owns("Necromancer") then bot.drop.add("Creature Shard") end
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
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(VOID_AURA, "bank")
    if stored > 0 then
        print("Void Aura: withdrawing " .. stored .. " from the bank")
        Shared.withdrawBank(VOID_AURA)
    end
    if auras() >= quant then
        print("Void Aura: already holding " .. auras() .. " (target " .. quant .. ")")
        return true
    end
    if opts.getSDKA then
        local ok, err, capped = ensureSDKA()
        if not ok then
            print("Void Aura: " .. tostring(err))
            return false, err, capped
        end
    end
    print("Void Aura: farming to " .. quant .. " (holding " .. auras() .. ")")
    if armorInBag() then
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

function M.main(quant)
    return M.farm(quant, {
        getSDKA = input("Get SDKA first", "Yes") == "Yes",
    })
end

if IS_MAIN then
    M.main()
end

return M
