--- name: Necrotic Sword of Doom
--- keywords: necrotic sword of doom, nsod, necrotic, sword, doom, shadowfall, void aura, sdka
--- select[Pre Farm]: No, Yes
--- select[Get SDKA first]: Yes, No
--- select[Skip Necromancer grind]: No, Yes

-- Necrotic Sword of Doom, ported from Evil/NSoD/CoreNSOD.cs
-- (GetNSOD) and 0NecroticSwordOfDoom.cs: stock Barium from the
-- Mine Crafting daily, then build the Blade, Hilt and Aura chains
-- (quests 4433/4434/4435-4436 under Energized pieces under the
-- Necrotic pieces, all bought from the Shadowfall shop 793), the
-- Doom Heart off ULTRA Sepulchure, 800 Void Auras, and the sword
-- itself, then the character-page badge quest (7652). From scratch
-- the farm spends 7500 Void Auras (Skua's PreFarm accounting: 2910
-- hilt, 460 blade, 3330 aura, 800 merge). Merge costs and drop
-- monsters cross-checked on the wiki's Necrotic Sword of Doom
-- (Shop) page and the piece pages (tools/aqw-wiki).
--
-- Materials are farmed just in time the way Skua farms them with
-- PreFarm off; opts.preFarm instead farms the tallies up front
-- (1600 Cavern Celestite, 5100 Bone Dust, 10000 Undead Energy,
-- 2 Primarch's Hilts, 2 Blade Essences, 31 Chaorrupted Hourglasses,
-- 4 Scrolls of Dark Arts, the Doom Heart, and the counted Void
-- Auras) before the merges start.
--
-- Barium comes one per Mine Crafting daily, so a fresh account's
-- run can stop capped for the day: rerunning tomorrow resumes
-- from whatever the bag and bank already hold (every step checks
-- first). The other daily-bound steps are Void Auras
-- (bots/farm/void-aura).
--
-- Get SDKA first (members only, on by default) farms Sepulchure's
-- DoomKnight Armor first through bots/items/boosted/
-- sepulchures-doomknight-armor when it is not owned yet, so the
-- Void Aura step can use the faster Commanding Shadow Essences
-- method; a run the Hard Core Metals dailies cap stops capped and
-- resumes the armor next day. Without it the armor is only used
-- when already owned.
--
-- FindAura changes back to the class worn before the Necromancer
-- rank-up afterwards (Skua's GearStore restore), so the rest of
-- the farm does not fight on in the Necromancer.
--
-- Skip Necromancer grind (opts.skipNecromancer) skips that
-- acquire/rank-up entirely: the aura quest is picked by the
-- Necromancer already owned (merge version -> 4435, otherwise
-- the AC version -> 4436), and with neither owned at rank 10
-- the aura quest refuses and the run stops there.
--
-- Not ported, matching the other ports: Skua's EquipClass(Solo/Farm/Dodge)
-- swaps (fights use the equipped class, so bring a solo-capable
-- one for ULTRA
-- Sepulchure, Ultra Vordred, the Primarch and Iadoa), and its
-- publicRoom pins (travel joins the configured room). Cavern
-- Celestite is drop-hunted in battleunderc, where the wiki lists
-- it as a plain drop, instead of Skua's SoulSearching registered
-- quest loop. The Dragonoid of Hours is hunted before Iadoa
-- kills: carried, it blocks his Astral Shift (wiki).
--
-- M.getNSOD(opts) is exported; opts.preFarm pre-farms materials,
-- opts.getSDKA farms SDKA first, opts.skipNecromancer skips the
-- Necromancer acquire/rank-up in the aura step.
-- M.getNBOD(opts) continues from the sword to the Necrotic Blade
-- of Doom (750 more Void Auras, a Void Essentia off
-- Flibbitiestgibbet, and the buy that spends the sword).

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")
local MineCrafting = require("lib.minecrafting")
local VoidAura = require("bots.farm.void-aura")
local Necromancer = require("bots.class.necromancer")

local SWORD = "Necrotic Sword of Doom"
local SHOP_ID = 793
local SHOP_MAP = "shadowfall"
local BADGE_QUEST = 7652

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

local function have(item, qty)
    return bot.inventory.count(item) >= (qty or 1)
end

local getSDKAFirst = false
local skipNecromancer = false

local function voidAuras(quant)
    local ok, err, capped = VoidAura.farm(quant, { getSDKA = getSDKAFirst })
    if ok then return true end
    return false, err or ("Void Aura did not reach " .. quant), capped
end

local function runSteps(steps)
    for _, step in ipairs(steps) do
        local ok, err, capped = step()
        if not ok then return false, err, capped end
    end
    return true
end

local function huntDrop(map, monster, item, qty, opts)
    if have(item, qty) then return true end
    bot.drop.add(item)
    print("NecroticSwordOfDoom: hunting " .. item .. " from " .. monster
        .. " (" .. bot.inventory.count(item) .. "/" .. qty .. ")")
    local ok, err = Shared.huntMonster(map, monster, item, qty,
        opts or { timeout = false })
    if not ok then return false, err end
    return true
end

local function buyAndWait(item, qty)
    return Shared.buyAndWait(SHOP_ID, SHOP_MAP, item, qty)
end

local function findQuest(questId, reward, ingredients)
    if have(reward) then return true end
    bot.drop.add(reward)
    local q, acceptErr = Shared.acceptQuest(questId)
    if not q then
        return false, "quest " .. questId .. " did not accept: "
            .. tostring(acceptErr)
    end
    local ok, err, capped = runSteps(ingredients)
    if not ok then return false, err, capped end
    local before = bot.inventory.count(reward)
    local turned, turnErr = Shared.turnIn(q, { register_rewards = true })
    if not turned then
        return false, "quest " .. questId .. " turn-in failed: "
            .. tostring(turnErr)
    end
    if not Shared.waitFor(reward, before + 1, { timeout = 5000 }) then
        return false, tostring(reward) .. " did not arrive after quest "
            .. questId .. " turn-in"
    end
    return true
end

-- Materials

local function bladeEssence(quant)
    return huntDrop("chaoscrypt", "Chaorrupted Armor", "Blade Essence", quant)
end

local function primarchHilt(quant)
    return huntDrop("bosschallenge", "Colossal Primarch",
        "Primarch's Hilt", quant)
end

local function scrollDarkArts(quant)
    return huntDrop("epicvordred", "Ultra Vordred",
        "(Necro) Scroll of Dark Arts", quant)
end

local function cHourglass(quant)
    if have("Chaorrupted Hourglass", quant) then return true end
    if not Shared.ensureBag("Dragonoid of Hours", 1) then
        local ok, err = huntDrop("mqlesson", "Dragonoid",
            "Dragonoid of Hours", 1)
        if not ok then return false, err end
    end
    return huntDrop("timespace", "Chaos Lord Iadoa",
        "Chaorrupted Hourglass", quant)
end

local function cavernCelestite(quant)
    if have("Cavern Celestite", quant) then return true end
    bot.drop.add("Cavern Celestite")
    print("NecroticSwordOfDoom: hunting Cavern Celestite in battleunderc ("
        .. bot.inventory.count("Cavern Celestite") .. "/" .. quant .. ")")
    local ok, err = Shared.huntWithCheckpoint({
        item = "Cavern Celestite", qty = quant, map = "battleunderc",
        timeout = false,
    })
    if not ok then return false, err end
    return true
end

local function battleUnderB(item, qty)
    if have(item, qty) then return true end
    if item == "Undead Energy" then
        local ok, err = MineCrafting.unlock()
        if not ok then return false, err end
    end
    bot.drop.add(item)
    print("NecroticSwordOfDoom: farming " .. item .. " in battleunderb ("
        .. bot.inventory.count(item) .. "/" .. qty .. ")")
    local ok, err = Shared.huntInCell("battleunderb", "Enter", "Spawn", nil,
        item, qty, { timeout = false })
    if not ok then return false, err end
    return true
end

local function bonesVoidRealm(quant)
    if have("Bones from the Void Realm", quant) then return true end
    return runSteps({
        function() return battleUnderB("Bone Dust", quant * 50) end,
        function() return voidAuras(quant * 50) end,
        function() return buyAndWait("Bones from the Void Realm", quant) end,
    })
end

local function timeLordNecro(quant)
    if have("Time Lord's Necronomicon", quant) then return true end
    return runSteps({
        function() return cHourglass(quant * 10) end,
        function() return scrollDarkArts(quant) end,
        function() return voidAuras(quant * 100) end,
        function() return buyAndWait("Time Lord's Necronomicon", quant) end,
    })
end

local function bariumOfDoom(quant)
    if have("Barium of Doom", quant) then return true end
    local ok, err, capped = voidAuras(quant * 50)
    if not ok then return false, err, capped end
    ok, err, capped = MineCrafting.ensure("Barium", quant)
    if not ok then return false, err, capped end
    return buyAndWait("Barium of Doom", quant)
end

-- Skua's Barium progress score: an owned aura counts 1, each blade
-- tier counts its place (Unenhanced 1, Energized 2, Necrotic 3),
-- plus Barium and Barium of Doom held. At 4 the stock covers the
-- merges still ahead, so the daily is skipped.
local function bariumStock()
    Shared.withdrawBank("Barium")
    Shared.withdrawBank("Barium of Doom")
    local progress = 0
    for _, aura in ipairs({ "Unenhanced Aura", "Energized Aura",
        "Necrotic Sword's Aura" }) do
        if have(aura) then
            progress = progress + 1
            break
        end
    end
    local blades = { "Unenhanced Doom Blade", "Energized Blade",
        "Necrotic Sword's Blade" }
    for i, blade in ipairs(blades) do
        if have(blade) then progress = progress + i end
    end
    progress = progress + bot.inventory.count("Barium")
        + bot.inventory.count("Barium of Doom")
    if progress >= 4 then return true end
    local ok, err, capped = MineCrafting.ensure("Barium", 4 - progress)
    if not ok then return false, err, capped end
    return true
end

-- Unenhanced pieces (quests 4433/4434/4435-4436)

local function findBlade()
    return findQuest(4433, "Unenhanced Doom Blade", {
        function() return bladeEssence(1) end,
        function() return bariumOfDoom(1) end,
        function() return voidAuras(10) end,
    })
end

local function findHilt()
    return findQuest(4434, "Unenhanced Hilt", {
        function() return cavernCelestite(800) end,
        function() return battleUnderB("Undead Energy", 5000) end,
        function() return primarchHilt(1) end,
        function() return bonesVoidRealm(50) end,
        function() return voidAuras(10) end,
    })
end

local function findAura()
    if have("Unenhanced Aura") then return true end
    if not skipNecromancer then
        -- Skua wraps the Necromancer acquire/rank-up in a gear
        -- save/restore: the rank-up leaves the Necromancer worn, so
        -- put the class worn before it back on afterwards (also on
        -- failure, before the run stops). Capture the worn armor's
        -- item id as well as its name: restoring by id cannot miss
        -- on a name variant, and the log line shows what was captured
        -- when the restore is questioned.
        local worn = engine.inventory.equipped["ar"]
        local previousClass = Class.wornClassName() or bot.player.class
        local previousItemId = worn and worn.item_id or nil
        local ok, err = Necromancer.getNecromancer({ rankUp = true })
        local restored, restoreErr
        if previousClass ~= nil and previousClass ~= ""
            and tostring(previousClass):lower() ~= "necromancer" then
            restored, restoreErr = Class.equipClass(previousClass, previousItemId)
            if restored then
                print("NecroticSwordOfDoom: changed back to " .. previousClass)
            end
        elseif previousClass ~= nil and previousClass ~= "" then
            -- Already wearing the Necromancer when this step was
            -- reached (an earlier run left it worn): farm on in the
            -- saved solo class instead of staying on the Necromancer,
            -- when a solo set is saved.
            restored, restoreErr = Class.useSet("solo")
            if restored then
                print("NecroticSwordOfDoom: was already on Necromancer, "
                    .. "switched to the saved solo class")
            end
        else
            restoreErr = "no class was recorded as worn before the Necromancer step"
        end
        if not restored then
            print("NecroticSwordOfDoom: could not change back after the "
                .. "Necromancer step: " .. tostring(restoreErr)
                .. " (continuing with equipped class)")
        end
        if not ok then return false, err end
    end
    -- Skua picks between the two 'Create the Doom Blade's Aura'
    -- quests by the Necromancer already owned (item 8012 is the
    -- merge-shop class): merge version -> 4435, otherwise the
    -- AC version -> 4436.
    local questId = bot.inventory.owns(8012) and 4435 or 4436
    return findQuest(questId, "Unenhanced Aura", {
        function() return findBlade() end,
        function() return findHilt() end,
        function() return timeLordNecro(1) end,
        function() return cHourglass(2) end,
        function() return scrollDarkArts(1) end,
        function() return voidAuras(10) end,
    })
end

-- Energized and Necrotic pieces

local function energizedBlade()
    if have("Energized Blade") then return true end
    return runSteps({
        findBlade,
        function() return bariumOfDoom(1) end,
        function() return voidAuras(100) end,
        function() return buyAndWait("Energized Blade") end,
    })
end

local function energizedHilt()
    if have("Energized Hilt") then return true end
    return runSteps({
        findHilt,
        function() return bonesVoidRealm(1) end,
        function() return voidAuras(100) end,
        function() return buyAndWait("Energized Hilt") end,
    })
end

local function energizedAura()
    if have("Energized Aura") then return true end
    return runSteps({
        findAura,
        function() return timeLordNecro(1) end,
        function() return voidAuras(150) end,
        function() return buyAndWait("Energized Aura") end,
    })
end

local function nsBlade()
    if have("Necrotic Sword's Blade") then return true end
    return runSteps({
        energizedBlade,
        function() return bariumOfDoom(1) end,
        function() return voidAuras(200) end,
        function() return buyAndWait("Necrotic Sword's Blade") end,
    })
end

local function nsHilt()
    if have("Necrotic Sword's Hilt") then return true end
    return runSteps({
        energizedHilt,
        function() return bonesVoidRealm(1) end,
        function() return voidAuras(200) end,
        function() return buyAndWait("Necrotic Sword's Hilt") end,
    })
end

local function nsAura()
    if have("Necrotic Sword's Aura") then return true end
    return runSteps({
        energizedAura,
        function() return timeLordNecro(1) end,
        function() return voidAuras(300) end,
        function() return buyAndWait("Necrotic Sword's Aura") end,
    })
end

local function doomHeart()
    return huntDrop("sepulchurebattle", "ULTRA Sepulchure", "Doom Heart", 1)
end

-- Skua's PreFarmSteps tallies, discounted for pieces already owned.
local function preFarm()
    if have(SWORD) then return true end
    local hiltVA, bladeVA, auraVA = 2910, 460, 3330
    if have("Unenhanced Hilt") then
        hiltVA = hiltVA - 2510
    elseif have("Energized Hilt") then
        hiltVA = hiltVA - 2760
    elseif have("Necrotic Sword's Hilt") then
        hiltVA = 0
    end
    if have("Unenhanced Aura") then
        auraVA = auraVA - 3320
    elseif have("Energized Aura") then
        auraVA = auraVA - 400
    elseif have("Necrotic Sword's Aura") then
        auraVA = 0
    end
    if have("Unenhanced Doom Blade") then
        bladeVA = bladeVA - 460
    elseif have("Energized Blade") then
        bladeVA = bladeVA - 250
    elseif have("Necrotic Sword's Blade") then
        bladeVA = 0
    end
    local totalVA = math.max(hiltVA, 0) + math.max(bladeVA, 0)
        + math.max(auraVA, 0) + 800
    print("NecroticSwordOfDoom: pre-farm, Void Auras to "
        .. totalVA .. " for hilt, blade, aura and the merge")
    return runSteps({
        function() return voidAuras(totalVA) end,
        function() return cavernCelestite(1600) end,
        function() return battleUnderB("Bone Dust", 5100) end,
        function() return battleUnderB("Undead Energy", 10000) end,
        function() return primarchHilt(2) end,
        function() return bladeEssence(2) end,
        function() return cHourglass(31) end,
        function() return scrollDarkArts(4) end,
        doomHeart,
    })
end

local function badgeQuest()
    if Shared.chainCompleted(bot.quest(BADGE_QUEST)) then return true end
    print("NecroticSwordOfDoom: getting the character page badge (quest "
        .. BADGE_QUEST .. ")")
    local ok, err = Class.runQuest(BADGE_QUEST, {
        { map = "graveyard", monster = "Skeletal Warrior",
            item = "Arcane Parchment", qty = 1 },
    })
    if not ok then return false, err end
    return true
end

local function getNSODRun(opts)
    opts = opts or {}
    if bot.inventory.owns(SWORD) then
        print("NecroticSwordOfDoom: already owned")
    else
        if not have("Necrotic Sword's Blade") then
            print("NecroticSwordOfDoom: Barium stock (Mine Crafting daily)")
            local ok, err, capped = bariumStock()
            if not ok then return false, err, capped end
        end
        if opts.preFarm then
            local ownedPiece = have("Necrotic Sword's Blade")
                or have("Necrotic Sword's Hilt")
                or have("Necrotic Sword's Aura")
            if ownedPiece then
                print("NecroticSwordOfDoom: pre-farm skipped, "
                    .. "a necrotic piece is already owned")
            else
                local ok, err, capped = preFarm()
                if not ok then return false, err, capped end
            end
        end

        local steps = {
            { "Necrotic Sword's Blade", nsBlade },
            { "Necrotic Sword's Hilt", nsHilt },
            { "Necrotic Sword's Aura", nsAura },
            { "Doom Heart", doomHeart },
            { "Void Auras x800", function() return voidAuras(800) end },
            { SWORD, function() return buyAndWait(SWORD) end },
        }
        for _, step in ipairs(steps) do
            print("NecroticSwordOfDoom: " .. step[1])
            local ok, err, capped = step[2]()
            if not ok then return false, err, capped end
        end
    end

    local ok, err, capped = badgeQuest()
    if not ok then return false, err, capped end
    print("NecroticSwordOfDoom: acquired")
    return true
end

local function getNBODRun(opts)
    if bot.inventory.owns("Necrotic Blade of Doom") then
        print("NecroticSwordOfDoom: Necrotic Blade of Doom already owned")
        return true
    end
    local ok, err, capped = getNSODRun(opts)
    if not ok then return false, err, capped end
    ok, err, capped = voidAuras(750)
    if not ok then return false, err, capped end
    if not have("Void Essentia") then
        print("NecroticSwordOfDoom: hunting Flibbitiestgibbet for "
            .. "Void Essentia (bring an army or a strong solo class)")
        ok, err = huntDrop("voidflibbi", "Flibbitiestgibbet",
            "Void Essentia", 1, {})
        if not ok then return false, err end
    end
    ok, err = buyAndWait("Necrotic Blade of Doom")
    if not ok then return false, err end
    print("NecroticSwordOfDoom: Necrotic Blade of Doom acquired; "
        .. "buy the Necrotic Sword of Doom back with AdventureCoins "
        .. "Buy-Back if you still need it")
    return true
end

local function withNSODOptions(opts, run)
    local previousSDKA = getSDKAFirst
    local previousSkip = skipNecromancer
    getSDKAFirst = opts ~= nil and opts.getSDKA == true
    skipNecromancer = opts ~= nil and opts.skipNecromancer == true
    local ok, err, capped = run()
    getSDKAFirst = previousSDKA
    skipNecromancer = previousSkip
    return ok, err, capped
end

function M.getNSOD(opts)
    opts = opts or {}
    return withNSODOptions(opts, function() return getNSODRun(opts) end)
end

function M.getNBOD(opts)
    opts = opts or {}
    return withNSODOptions(opts, function() return getNBODRun(opts) end)
end

M.acquire = M.getNSOD
M.bonesVoidRealm = bonesVoidRealm

function M.main()
    local ok, err, capped = M.getNSOD({
        preFarm = input("Pre Farm", "No") == "Yes",
        getSDKA = input("Get SDKA first", "Yes") == "Yes",
        skipNecromancer = input("Skip Necromancer grind", "No") == "Yes",
    })
    if not ok then
        print("NecroticSwordOfDoom: " .. tostring(err))
        print("NecroticSwordOfDoom: not acquired")
        return capped == true
    end
    return true
end

if IS_MAIN then
    M.main()
end

return M
