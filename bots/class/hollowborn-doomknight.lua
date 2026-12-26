--- name: Hollowborn DoomKnight
--- keywords: hollowborn doomknight, hollowborn doom knight, hdk, dark knight, doomknight, class, doom fragment, dark fragment, doomblade, hollowborn doomblade, shadow of fate
--- select[Pre Farm]: Yes, No

-- Hollowborn DoomKnight, the full chain, ported from
-- Hollowborn/HollowbornDoomKnight (0RunAll's GetAll) in
-- refs/skua-scripts: A Dark Knight (8413) farms Dark Fragments
-- and chooses the five head items, A Dark Knight Rises (8414)
-- turns Dark Fragments into Doom Fragments plus the Classic
-- Hollowborn DoomKnight, A Dark Knight Falls (8415) pays the
-- Hollowborn Empress' Blade and Hollowborn DoomBlade, and A
-- Dark Knight Returns (8416, level 100) pays the Hollowborn
-- DoomKnight class itself with the Helm, Shade and Sword of
-- Doom. All four share chain slot 435 (values 1-4, levels
-- 65/65/65/100) and need Lae's Hardcore Contract to accept.
-- Item quantities come from the quest definitions.
--
-- Reused instead of reimplemented: Lae's Hardcore Contract,
-- Hollowborn Shadow of Fate and the whole 8415 DoomBlade leg
-- (bots/items/boosted/radiant-goddess-of-war, whose helpers this
-- script uses), Sepulchure's DoomKnight Armor
-- (bots/items/boosted/sepulchures-doomknight-armor), Sepulchure's
-- Original Helm (bots/items/sepulchures-original-helm), the
-- Necrotic Sword of Doom and its Bones from the Void Realm farm
-- (bots/items/boosted/necrotic-sword-of-doom), Evil rank 10
-- (bots/rep/evil), leveling (bots/farm/leveling), the DoomVault
-- Binky cell (bots/story/doomvault) and the tercessuinotlim
-- unlock (bots/story/nation/tercessuinotlim). The final stage
-- needs the Armor to accept 8416, and the Armor is members
-- only, so a non-member stops there with the earlier stages
-- done. Dark Energy only drops once Dark Spirit Donation
-- (2090) is complete for non-members, the way Skua checks.
--
-- Not ported, matching the other ports: Skua's
-- EquipClass(Solo/Farm) swaps and public-room hunts (fights use
-- the equipped class, so bring a solo-capable one for Shadow
-- Lord, Ultra Vordred, ULTRA Sepulchure and Desolich), the
-- SetAchievement/UpdateQuest fakes before the Weapon Imprint
-- hunts (the DoomVault B story the DoomBlade leg runs first
-- covers the access), and class rank-up.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Leveling = require("bots.farm.leveling")
local EvilRep = require("bots.rep.evil")
local Radiant = require("bots.items.boosted.radiant-goddess-of-war")
local SDKA = require("bots.items.boosted.sepulchures-doomknight-armor")
local OriginalHelm = require("bots.items.sepulchures-original-helm")
local NSoD = require("bots.items.boosted.necrotic-sword-of-doom")
local DoomVault = require("bots.story.doomvault.doomvault")
local Tercessuinotlim = require("bots.story.nation.tercessuinotlim")

local LABEL = "HollowbornDoomKnight"
local CONTRACT = "Lae's Hardcore Contract"
local DARK_FRAGMENT = "Dark Fragment"
local DOOM_FRAGMENT = "Doom Fragment"
local CLASSIC = "Classic Hollowborn DoomKnight"
local CLASS = "Hollowborn DoomKnight"
local SCROLL = "(Necro) Scroll of Dark Arts"
local IMPRINT = "Weapon Imprint"

local HEAD_ITEMS = {
    "Hollowborn Doom Visage",
    "Hollowborn DoomKnight Helm",
    "Hollowborn DoomKnight Hood",
    "Hollowborn Doom Cloak",
    "Hollowborn Doom Cape",
}
local FALLS_ITEMS = { "Hollowborn Empress' Blade", "Hollowborn DoomBlade" }
local RETURNS_ITEMS = {
    CLASS,
    "Hollowborn Sepulchure's Helm",
    "Hollowborn Doom Shade",
    "Hollowborn Sword of Doom",
}

local function say(text)
    print(LABEL .. ": " .. text)
end

local function owns(item)
    return bot.inventory.owns(item)
end

local function ensureBagItem(item, qty)
    return Radiant.ensureBagItem(item, qty)
end

local function ensureLevel(level)
    if (tonumber(engine.player.level) or 0) >= level then return true end
    if not Leveling.main(level) then
        return false, "level " .. level .. " not reached"
    end
    return true
end

local function ensureEvilRank10()
    if (bot.faction("Evil").rank or 0) >= 10 then return true end
    if not EvilRep.main(10) then
        return false, "Evil rank 10 did not complete"
    end
    return true
end

local function ensureContract()
    local ok, err = Radiant.ensureHardcoreContract()
    if not ok then return false, err end
    ok, err = ensureBagItem(CONTRACT, 1)
    if not ok then return false, CONTRACT .. ": " .. tostring(err) end
    return true
end

-- Banks every bag copy of an item (equipment drops pile up one
-- CharItemID per copy), stopping when a deposit makes no progress.
local function bankAll(item)
    for _ = 1, 25 do
        if bot.inventory.count(item) < 1 then return end
        local before = bot.inventory.count(item)
        pcall(bot.inventory.bankDeposit, item)
        bot.wait(250)
        if bot.inventory.count(item) >= before then return end
    end
end

local function bankHeadItems()
    for _, item in ipairs(HEAD_ITEMS) do
        if bot.inventory.count(item) > 0 then
            pcall(bot.inventory.bankDeposit, item)
        end
    end
end

local function ensureAdkIngredients(q)
    if not ensureBagItem("Empowered Essence", 10) then
        bot.drop.add("Empowered Essence")
        local ok, err = Shared.huntInCell("shadowrealmpast", "Enter",
            "Spawn", nil, "Empowered Essence", 10,
            { timeout = false, quest = q })
        if not ok then
            return false, "Empowered Essence hunt failed: " .. tostring(err)
        end
    end
    if not ensureBagItem("Shadowscythe Venom Head", 1) then
        local ok, err = Radiant.ensureGold(100000)
        if not ok then return false, err end
        ok, err = Shared.buyAndWait(89, "shadowfall",
            "Shadowscythe Venom Head")
        if not ok then
            return false, "Shadowscythe Venom Head buy failed: "
                .. tostring(err)
        end
    end
    if not ensureBagItem("Shadowworn", 1) then
        bot.drop.add("Shadowworn")
        local ok, err = Shared.huntMonster("shadowrealmpast", "Shadow Lord",
            "Shadowworn", 1, { timeout = false, quest = q })
        if not ok then return false, "Shadowworn hunt failed: " .. tostring(err) end
    end
    if not ensureBagItem("Hollow Soul", 10) then
        bot.drop.add("Hollow Soul")
        local ok, err = Shared.huntInCell("shadowrealm", "r9", "Left", nil,
            "Hollow Soul", 10, { timeout = false, quest = q })
        if not ok then return false, "Hollow Soul hunt failed: " .. tostring(err) end
    end
    return true
end

-- Dark Fragments through 8413, choosing the first head item not
-- yet owned each turn-in so the five collectibles complete over
-- the farming, Skua's EnsureCompleteChoose. Head items are
-- banked at the end, the way Skua banks them.
local function ensureDarkFragments(quant)
    if ensureBagItem(DARK_FRAGMENT, quant) then return true end
    local ok, err = ensureLevel(65)
    if not ok then return false, err end
    ok, err = ensureEvilRank10()
    if not ok then return false, err end
    ok, err = ensureContract()
    if not ok then return false, err end
    say("Dark Fragment " .. bot.inventory.count(DARK_FRAGMENT)
        .. "/" .. quant .. " (8413)")
    bot.drop.add({ DARK_FRAGMENT })
    for _, item in ipairs(HEAD_ITEMS) do bot.drop.add(item) end
    local stalls = 0
    while bot.inventory.count(DARK_FRAGMENT) < quant do
        local q, acceptErr = Shared.acceptQuest(8413)
        if not q then
            return false, "quest 8413 did not accept: " .. tostring(acceptErr)
        end
        ok, err = ensureAdkIngredients(q)
        if not ok then return false, err end
        local choice
        for _, item in ipairs(HEAD_ITEMS) do
            if not owns(item) then choice = item break end
        end
        local before = bot.inventory.count(DARK_FRAGMENT)
        local turned, turnErr = Shared.turnIn(q, { choice = choice,
            register_rewards = false, wait_rewards = false })
        if not turned then
            return false, "quest 8413 turn-in failed: " .. tostring(turnErr)
        end
        if Shared.waitFor(DARK_FRAGMENT, before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 5 then
                return false, "Dark Fragment did not arrive after quest 8413"
            end
        end
        say("Dark Fragment " .. bot.inventory.count(DARK_FRAGMENT)
            .. "/" .. quant)
    end
    bankHeadItems()
    return true
end

-- Doomatter is a tercessuinotlim merge: one Receipt of Swindle
-- (gold row) per 10 Doomatter, the pattern the DoomBlade leg
-- uses for its 50.
local function ensureDoomatter(qty)
    if ensureBagItem("Doomatter", qty) then return true end
    local ok, err = Tercessuinotlim.ensureUnlocked()
    if not ok then return false, "tercessuinotlim: " .. tostring(err) end
    local missing = qty - bot.inventory.count("Doomatter")
    local receipts = math.ceil(missing / 10)
    ok, err = Radiant.ensureGold(receipts * 300000)
    if not ok then return false, err end
    ok, err = Shared.buyAndWait(1951, "tercessuinotlim",
        "Receipt of Swindle", receipts)
    if not ok then
        return false, "Receipt of Swindle buy failed: " .. tostring(err)
    end
    ok, err = ensureBagItem("Receipt of Swindle", receipts)
    if not ok then return false, err end
    ok, err = Shared.buyAndWait(1951, "tercessuinotlim", "Doomatter", qty)
    if not ok then return false, "Doomatter merge failed: " .. tostring(err) end
    ok, err = ensureBagItem("Doomatter", qty)
    if not ok then return false, "Doomatter: " .. tostring(err) end
    return true
end

-- Doom Fragments through 8414. Ingredients? comes from Binky in
-- doomvault r5 (Skua's non-member route; the member Ultra
-- Kathool route is not ported, matching the DoomBlade leg).
local function ensureDoomFragments(quant)
    if ensureBagItem(DOOM_FRAGMENT, quant) then return true end
    local ok, err = ensureLevel(65)
    if not ok then return false, err end
    ok, err = ensureContract()
    if not ok then return false, err end
    local _, chainWarn = Shared.updateChain(3008)
    if chainWarn then print(LABEL .. ": " .. tostring(chainWarn)) end
    say("Doom Fragment " .. bot.inventory.count(DOOM_FRAGMENT)
        .. "/" .. quant .. " (8414)")
    bot.drop.add(DOOM_FRAGMENT)
    local stalls = 0
    while bot.inventory.count(DOOM_FRAGMENT) < quant do
        local q, acceptErr = Shared.acceptQuest(8414)
        if not q then
            return false, "quest 8414 did not accept: " .. tostring(acceptErr)
        end
        if not ensureBagItem(DARK_FRAGMENT, 5) then
            ok, err = ensureDarkFragments(5)
            if not ok then return false, err end
        end
        ok, err = ensureDoomatter(10)
        if not ok then return false, err end
        if not ensureBagItem("Ingredients?", 10) then
            local entered, enterErr = DoomVault.enterCell("r5")
            if not entered then
                return false, "doomvault r5: " .. tostring(enterErr)
            end
            bot.drop.add("Ingredients?")
            bot.combat.rules("Binky", "rules.binky")
            local hunted, huntErr = Shared.huntInCell("doomvault", "r5",
                "Left", "Binky", "Ingredients?", 10,
                { timeout = false, quest = q })
            if not hunted then
                return false, "Ingredients? hunt failed: " .. tostring(huntErr)
            end
        end
        if not ensureBagItem("Worshipper of Doom", 1) then
            bot.drop.add("Worshipper of Doom")
            local hunted, huntErr = Shared.huntMonster("lumafortress",
                "Corrupted Luma", "Worshipper of Doom", 1,
                { timeout = false, quest = q })
            if not hunted then
                return false, "Worshipper of Doom hunt failed: "
                    .. tostring(huntErr)
            end
        end
        if not ensureBagItem("Shadow DoomReaver", 1) then
            bot.drop.add("Shadow DoomReaver")
            local hunted, huntErr = Shared.huntMonster("shadowrealmpast",
                "Shadow Lord", "Shadow DoomReaver", 1,
                { timeout = false, quest = q })
            if not hunted then
                return false, "Shadow DoomReaver hunt failed: "
                    .. tostring(huntErr)
            end
        end
        local before = bot.inventory.count(DOOM_FRAGMENT)
        local turned, turnErr = Shared.turnIn(q,
            { register_rewards = false, wait_rewards = false })
        if not turned then
            return false, "quest 8414 turn-in failed: " .. tostring(turnErr)
        end
        if Shared.waitFor(DOOM_FRAGMENT, before + 1, { timeout = 5000 }) then
            stalls = 0
        else
            stalls = stalls + 1
            if stalls >= 3 then
                return false, "Doom Fragment did not arrive after quest 8414"
            end
        end
        say("Doom Fragment " .. bot.inventory.count(DOOM_FRAGMENT)
            .. "/" .. quant)
    end
    bankAll(CLASSIC)
    return true
end

local function ensureFalls()
    for _, item in ipairs(FALLS_ITEMS) do
        if not owns(item) then
            say("Hollowborn DoomBlade and Empress' Blade (8415)")
            local ok, err = Radiant.ensureHollowbornDoomBlade()
            if not ok then return false, err end
            break
        end
    end
    for _, item in ipairs(FALLS_ITEMS) do
        if not owns(item) then return false, item .. " did not arrive" end
    end
    return true
end

local function ensureReturns()
    for _, item in ipairs(RETURNS_ITEMS) do
        if not owns(item) then break end
        if item == RETURNS_ITEMS[#RETURNS_ITEMS] then return true end
    end
    say("Hollowborn DoomKnight (8416)")

    local q2090 = bot.quest(2090)
    q2090.ensureKnown()
    if not q2090.isCompleted() and not engine.player.upgraded then
        return false, "quest 2090 (Dark Spirit Donation) must be "
            .. "completed first: Dark Energy only drops for members "
            .. "for accounts that have not completed it"
    end

    local ok, err = ensureContract()
    if not ok then return false, err end
    ok, err = SDKA.getSDKA()
    if not ok then return false, err end
    ok, err = OriginalHelm.getOriginalHelm()
    if not ok then
        return false, "Sepulchure's Original Helm: " .. tostring(err)
    end
    ok, err = NSoD.getNSOD()
    if not ok then return false, err end
    ok, err = Radiant.ensureHollowbornShadowOfFate()
    if not ok then return false, err end
    ok, err = ensureLevel(100)
    if not ok then return false, err end

    ok, err = ensureDoomFragments(10)
    if not ok then return false, err end
    ok, err = ensureDarkFragments(30)
    if not ok then return false, err end
    ok, err = NSoD.bonesVoidRealm(1)
    if not ok then return false, err end

    local q, acceptErr = Shared.acceptQuest(8416)
    if not q then
        return false, "quest 8416 did not accept: " .. tostring(acceptErr)
    end

    if not ensureBagItem("Dark Energy", 10000) then
        bot.drop.add("Dark Energy")
        local hunted, huntErr = Shared.huntInCell("dwarfhold", "r2",
            "Left", "Chaos Drow", "Dark Energy", 10000,
            { timeout = false, quest = q })
        if not hunted then
            return false, "Dark Energy hunt failed: " .. tostring(huntErr)
        end
    end
    if not ensureBagItem(SCROLL, 3) then
        bot.drop.add(SCROLL)
        local hunted, huntErr = Shared.huntMonster("epicvordred",
            "Ultra Vordred", SCROLL, 3, { timeout = false })
        if not hunted then
            return false, SCROLL .. " hunt failed: " .. tostring(huntErr)
        end
    end
    if not ensureBagItem("Doom Heart", 1) then
        bot.drop.add("Doom Heart")
        local hunted, huntErr = Shared.huntMonster("sepulchurebattle",
            "ULTRA Sepulchure", "Doom Heart", 1, { timeout = false })
        if not hunted then
            return false, "Doom Heart hunt failed: " .. tostring(huntErr)
        end
    end
    if not ensureBagItem(IMPRINT, 12) then
        bot.drop.add(IMPRINT)
        local hunted, huntErr = Shared.huntInCell("doomvaultb", "r26",
            "Left", "Undead Raxgore", IMPRINT, 12, { timeout = false })
        if not hunted then
            return false, "Weapon Imprint hunt failed: " .. tostring(huntErr)
        end
    end
    if not ensureBagItem("Desolich's Dark Horn", 3) then
        bot.drop.add("Desolich's Dark Horn")
        local hunted, huntErr = Shared.huntMonster("Desolich", "Desolich",
            "Desolich's Dark Horn", 3, { timeout = false })
        if not hunted then
            return false, "Desolich's Dark Horn hunt failed: "
                .. tostring(huntErr)
        end
    end

    for _, need in ipairs({
        { DARK_FRAGMENT, 30 },
        { DOOM_FRAGMENT, 10 },
        { "Dark Energy", 10000 },
        { SCROLL, 3 },
        { "Doom Heart", 1 },
        { IMPRINT, 12 },
        { "Bones from the Void Realm", 1 },
        { "Desolich's Dark Horn", 3 },
    }) do
        ok, err = ensureBagItem(need[1], need[2])
        if not ok then return false, need[1] .. ": " .. tostring(err) end
    end

    ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then return false, "quest 8416 turn-in failed: " .. tostring(err) end
    if not Shared.waitFor(CLASS, 1, { timeout = 10000 }) then
        return false, CLASS .. " did not arrive after quest 8416"
    end
    return true
end

local function allOwned()
    for _, item in ipairs(HEAD_ITEMS) do
        if not owns(item) then return false end
    end
    if not owns(CLASSIC) then return false end
    for _, item in ipairs(FALLS_ITEMS) do
        if not owns(item) then return false end
    end
    for _, item in ipairs(RETURNS_ITEMS) do
        if not owns(item) then return false end
    end
    return true
end

function M.getHollowbornDoomKnight(opts)
    opts = opts or {}
    if allOwned() then
        say("already acquired (full set owned)")
        return true
    end
    bot.drop.add({ DARK_FRAGMENT, DOOM_FRAGMENT, SCROLL, IMPRINT,
        "Dark Energy", "Doom Heart", "Desolich's Dark Horn",
        "Bones from the Void Realm" })
    for _, item in ipairs(HEAD_ITEMS) do bot.drop.add(item) end
    for _, item in ipairs(FALLS_ITEMS) do bot.drop.add(item) end
    for _, item in ipairs(RETURNS_ITEMS) do bot.drop.add(item) end

    local ok, err
    if opts.preFarm then
        ok, err = ensureDarkFragments(130)
        if not ok then return false, err end
        ok, err = ensureDoomFragments(15)
        if not ok then return false, err end
    end
    ok, err = ensureFalls()
    if not ok then return false, err end
    ok, err = ensureReturns()
    if not ok then return false, err end

    say("acquired: " .. table.concat(RETURNS_ITEMS, ", "))
    return true
end

M.acquire = M.getHollowbornDoomKnight
M.getAll = M.getHollowbornDoomKnight

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

function M.main()
    local ok, err = M.getHollowbornDoomKnight({
        preFarm = input("Pre Farm", "No") == "Yes",
    })
    if not ok then
        say(tostring(err or "not acquired"))
        return false
    end
    say("acquired")
    return true
end

if IS_MAIN then
    M.main()
end

return M
