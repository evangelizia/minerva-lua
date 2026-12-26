--- name: Legion Token
--- keywords: legion, token, dage, undead legion, paragon
--- select[Method]: Auto, Bright Paragon, Arcane Paragon, Spring Cleaning, Festive Paragon, Paragon Pet, Mounted Paragon, Thanatos Paragon, Ascended Paragon, Dreadnaught Paragon, Holiday Paragon, Hardcore Paragon, UW3017, Infernal Betrayal, Legion Castle, First Class Entertainment, Dreadrock

-- Legion Token farm: a port of CoreLegion.FarmLegionToken from the Skua
-- scripts. The Method select picks one method to run; Auto runs the cascade
-- in Skua's order. Each method gates on its pet, then loops its registered
-- quest(s): hunt the turn-in items, turn in for Legion Tokens -- until the
-- bag holds quant tokens (default 50000, the item's max stack). Every method also works on its
-- own through the module table, and main(quant, opts) takes opts.method
-- with the same values as the select.
--
-- The script fights with whatever class you have equipped; Skua's
-- per-method Farm/Solo class swaps are not ported.
-- Joining the Legion lives in bots/join-legion.lua (its quest 792 needs
-- 200 Combat Trophy from Bludrut Brawl held first); this script runs it
-- whenever a method needs it.

local IS_MAIN = bot.isMain()

local M = {}
local DEFAULT_QUANT = 50000
local TOKEN = "Legion Token"

local JoinLegion = require("bots.join-legion")
local Shared = require("lib.shared")

local function tokens()
    return bot.inventory.count(TOKEN)
end

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

-- Quests

local function acceptQuest(id)
    local q, err = Shared.acceptQuest(id)
    if not q then
        print("Legion Token: quest " .. id .. " did not accept: " .. tostring(err))
    end
    return q ~= nil
end

-- Turns one ready quest in and re-accepts it for the next round.
local function turnInQuest(id, prefer)
    local q = bot.quest(id)
    if not q.isReady() then return false end
    local choice, err = q.rewardChoice(prefer)
    if err then
        print("Legion Token: " .. err)
        return false
    end
    local ok, terr = q.turnIn(choice)
    if not ok then
        print("Legion Token: quest " .. id .. " turn-in failed: " .. tostring(terr))
        return false
    end
    q.accept()
    return true
end

-- Hunting

local function huntReq(req)
    local ok, err = Shared.huntWithCheckpoint(req, { timeout = false })
    if not ok then
        print("Legion Token: hunt " .. tostring(req.item) .. " failed: " .. tostring(err))
    end
    return ok, err
end

local function specOf(spec)
    if type(spec) == "number" then return { id = spec, prefer = TOKEN } end
    return { id = spec.id, prefer = spec.prefer or TOKEN }
end

-- The registered-quest loop every pet method shares: keep the quests
-- accepted, hunt each turn-in item, and turn in whatever is ready.
local function farmQuests(label, quant, specs, reqs)
    local accepted = {}
    for _, spec in ipairs(specs) do
        local normalized = specOf(spec)
        accepted[#accepted + 1] = normalized
        bot.quest(normalized.id).ensureKnown()
        if not acceptQuest(normalized.id) then return false end
    end
    local stalls = 0
    while tokens() < quant do
        for _, spec in ipairs(accepted) do
            if bot.quest(spec.id).status() ~= "accepted" then
                acceptQuest(spec.id)
            end
        end
        local before, turned = tokens(), 0
        local hopeless = false
        for _, req in ipairs(reqs) do
            if tokens() >= quant then break end
            local ok, err = huntReq(req)
            local reason = tostring(err or "")
            -- A hunt that proves the item drops nowhere obtainable in its
            -- room will prove the same next pass; only a turn-in already in
            -- hand is worth finishing the pass for.
            if not ok and (reason:find("nothing obtainable", 1, true)
                or reason:find("does not drop it", 1, true)) then
                hopeless = true
            end
            for _, spec in ipairs(accepted) do
                if turnInQuest(spec.id, spec.prefer) then turned = turned + 1 end
            end
        end
        if tokens() >= quant then break end
        if hopeless and tokens() == before and turned == 0 then
            print("Legion Token (" .. label .. "): a required item drops nowhere "
                .. "obtainable in its room, giving up on this method")
            return false
        end
        if tokens() == before and turned == 0 then
            stalls = stalls + 1
            if stalls >= 3 then
                print("Legion Token (" .. label .. "): no progress at "
                    .. tokens() .. "/" .. quant .. ", giving up on this method")
                return false
            end
        else
            stalls = 0
        end
        print("Legion Token (" .. label .. "): " .. tokens() .. "/" .. quant)
    end
    print("Legion Token (" .. label .. "): " .. tokens() .. "/" .. quant .. " reached")
    return true
end

local function buyFrom(shopId, map, name)
    local ok, err = Shared.buyIfMissing(shopId, map, name)
    if not ok then
        print("Legion Token: could not buy " .. name .. ": " .. tostring(err))
        return false
    end
    return true
end

-- Methods

local function petMethod(label, pet, specs, reqs, drops, joins)
    return function(quant, opts)
        quant = quant or DEFAULT_QUANT
        opts = opts or {}
        if tokens() >= quant then return true end
        if not bot.inventory.owns(pet) then
            print("Legion Token (" .. label .. "): skipped, " .. pet .. " not owned")
            return false
        end
        if joins and not JoinLegion.join() then return false end
        print("Legion Token: " .. label .. " method (" .. pet .. ")")
        if drops then
            for _, drop in ipairs(drops) do bot.drop.add(drop) end
        end
        return farmQuests(label, quant, specs, reqs)
    end
end

M.brightParagon = petMethod("Bright Paragon", "Bright Paragon Pet",
    { 4704, 4703 },
    {
        { item = "Badge of Loyalty", qty = 10, map = "brightfortress" },
        { item = "Badge of Corruption", qty = 8, map = "brightfortress" },
        { item = "Twisted Light Token", qty = 6, map = "brightfortress" },
        { item = "Dark Heart", qty = 10, map = "brightfortress" },
    },
    { "Legion Token Pile" }, true)

M.arcaneParagon = petMethod("Arcane Paragon", "Arcane Paragon Pet",
    { 4896 },
    {
        { item = "Granite Dracolich Soul", qty = 4, map = "dragonheart", monster = "Granite Dracolich" },
        { item = "Tempest Dracolich Soul", qty = 4, map = "dragonheart", monster = "Tempest Dracolich" },
        { item = "Inferno Dracolich Soul", qty = 4, map = "dragonheart", monster = "Inferno Dracolich" },
        { item = "Deluge Dracolich Soul", qty = 4, map = "dragonheart", monster = "Deluge Dracolich" },
    },
    nil, true)

M.festiveParagon = petMethod("Festive Paragon", "Festive Paragon Dracolich Rider",
    { 3968, 3969 },
    {
        { item = "Frost Heart", qty = 10, map = "frozenruins" },
        { item = "Light", qty = 6, map = "frozenruins" },
        { item = "Pail of Water", qty = 6, map = "frozenruins" },
        { item = "Blanket", qty = 6, map = "frozenruins" },
    },
    nil, true)

M.mountedParagon = petMethod("Mounted Paragon", "Mounted Paragon Pet",
    { 5604 },
    {
        { item = "Giant Coal Lump", qty = 10, map = "frozentower", monster = "Ice Wolf" },
        { item = "Small Coal Lump", qty = 8, map = "frozentower", monster = "Ice Wolf" },
    },
    nil, true)

M.thanatosParagon = petMethod("Thanatos Paragon", "Thanatos Paragon Pet",
    { 4100 },
    {
        { item = "Elemental Dragon Soul", qty = 20, map = "dragonheart", monster = "Zombie Dragon" },
    },
    nil, true)

M.ascendedParagon = petMethod("Ascended Paragon", "Ascended Paragon Pet",
    { 2747 },
    {
        { item = "Lord Brentan's Regal Blade", qty = 1, map = "tournament", monster = "Lord Brentan" },
        { item = "Roderick's Chaotic Bane", qty = 1, map = "tournament", monster = "Roderick" },
        { item = "Knight of Thorns' Sword", qty = 1, map = "tournament", monster = "Knight of Thorns" },
        { item = "Platinum of Johann Wryce", qty = 1, map = "tournament", monster = "Johann Wryce" },
        { item = "Khai Khaldun's Scimitar", qty = 1, map = "tournament", monster = "Khai Khaldun" },
    },
    nil, true)

M.dreadnaughtParagon = petMethod("Dreadnaught Paragon", "Paragon Dreadnaught Pet",
    { 5740, 5741 },
    {
        { item = "Stolen Guard", qty = 5, map = "laken", monster = "Augmented Guard" },
        { item = "Stolen Dog", qty = 6, map = "laken", monster = "Cyborg Dog" },
        { item = "Taken Axe", qty = 10, map = "laken", monster = "Mad Scientist" },
    },
    { "Circuit Board", "Blueprints" }, false)

M.holidayParagon = petMethod("Holiday Paragon", "Holiday Paragon Pet",
    { 3256 },
    {
        { item = "Spirit of Loyalty", qty = 6, map = "prison", monster = "King Alteon's Knight" },
        { item = "Spirit of Love", qty = 6, map = "battlewedding", monster = "Silver Knight" },
        { item = "Spirit of Good Will", qty = 6, map = "lycan", monster = "Lycan Knight" },
    },
    nil, true)

M.uw3017 = petMethod("UW3017", "UW3017 Pet",
    { 5738 },
    {
        { item = "Foreign Weapon", qty = 20, map = "underworld", monster = "Bloodfiend" },
        { item = "Foreign Equipment", qty = 20, map = "underworld", monster = "Bloodfiend" },
        { item = "Unknown Substance", qty = 20, map = "underworld", monster = "Bloodfiend" },
    },
    nil, true)

-- Time for Some Spring Cleaning: any of eight paragon pets opens its own
-- main quest; opts.clearPath adds the side quest the way the standalone
-- Skua script's config does.
local SHOGUN_PETS = {
    { pet = 84900, main = 9649, side = 9648 },
    { pet = 84899, main = 9646, side = 9645 },
    { pet = 84965, main = 9663, side = 9662 },
    { pet = 49926, main = 7073, side = 7072 },
    { pet = 47578, main = 6750, side = 6749 },
    { pet = 47614, main = 6756, side = 6754 },
    { pet = 38792, main = 5756, side = 5754 },
    { pet = 38621, main = 5755, side = 5753 },
}

function M.shogunParagon(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then return true end
    local found
    for _, row in ipairs(SHOGUN_PETS) do
        if bot.inventory.owns(row.pet) then found = row break end
        bot.wait(0)
    end
    if not found then
        print("Legion Token (Spring Cleaning): skipped, no listed paragon pet owned")
        return false
    end
    print("Legion Token: Spring Cleaning method (pet item " .. found.pet .. ")")
    local specs = { { id = found.main } }
    local reqs = {
        { item = "Nothing Heard", qty = 10, map = "fotia" },
        { item = "Nothing To See", qty = 10, map = "fotia" },
        { item = "Area Secured and Quiet", qty = 10, map = "fotia" },
    }
    if opts.clearPath then
        specs[#specs + 1] = { id = found.side }
        reqs[#reqs + 1] = { item = "Fotia Spirit Extinguished", qty = 7, map = "fotia" }
        reqs[#reqs + 1] = { item = "Fotia Elemental Vanquished", qty = 5, map = "fotia" }
        reqs[#reqs + 1] = { item = "Femme Cult Worshipper's Soul", qty = 2,
            map = "fotia", monster = "Femme Cult Worshiper" }
    end
    return farmQuests("Spring Cleaning", quant, specs, reqs)
end

-- Paragon Pet (item 11260): Phoenix Blades off the Red Dragon, quest 1703.
function M.paragonPet(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then return true end
    if not bot.inventory.owns(11260) then
        print("Legion Token (Paragon Pet): skipped, Paragon Pet (item 11260) not owned")
        return false
    end
    if not JoinLegion.join() then return false end
    print("Legion Token: Paragon Pet method")
    local done = farmQuests("Paragon Pet", quant, { 1703 }, {
        { item = "Phoenix Blade", qty = 1, map = "lair", monster = "Red Dragon" },
    })
    if done then
        for _, side in ipairs({ 11189, 11190 }) do
            bot.inventory.bankDeposit(side)
        end
    end
    return done
end

-- Hardcore Paragon Pet: the daily quest 3394 once, then ribs for 3393.
function M.hardcoreParagon(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then return true end
    if not bot.inventory.owns("Hardcore Paragon Pet") then
        print("Legion Token (Hardcore Paragon): skipped, Hardcore Paragon Pet not owned")
        return false
    end
    print("Legion Token: Hardcore Paragon method")
    local daily = bot.quest(3394)
    daily.ensureKnown()
    if daily.status() ~= "completed" and acceptQuest(3394) then
        huntReq({ item = "Chaorrupted Dark Fire", qty = 20,
            map = "chaosboss", monster = "Ultra Chaos Warlord" })
        turnInQuest(3394, TOKEN)
    end
    bot.combat.rules("Binky", "rules.binky")
    local done = farmQuests("Hardcore Paragon", quant, { 3393 }, {
        { item = "Dark Unicorn Rib", qty = 1, map = "doomvault", monster = "Binky" },
    })
    if done then
        for _, side in ipairs({ "BladeMaster's Dual Katanas", "Living BladeMaster", "Lesser Caladbolg" }) do
            bot.inventory.bankDeposit(side)
        end
    end
    return done
end

-- Infernal Caladbolg: quest 3722, plus the Spring Cleaning quest 5755
-- registered alongside when its pet is owned, as in CoreLegion.
function M.infernalBetrayal(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then return true end
    if not bot.inventory.owns("Infernal Caladbolg") then
        print("Legion Token (Infernal Betrayal): skipped, Infernal Caladbolg not owned")
        return false
    end
    if not JoinLegion.join() then return false end
    print("Legion Token: Infernal Legion Betrayal method")
    local specs = { { id = 3722 } }
    if bot.inventory.owns("Shogun Paragon Pet") then specs[#specs + 1] = { id = 5755 } end
    return farmQuests("Infernal Betrayal", quant, specs, {
        { item = "Betrayer Extinguished", qty = 5, map = "fotia", monster = "Fotia Elemental" },
        { item = "Fiend Felled", qty = 2, map = "evilwardage", monster = "Dreadfiend of Nulgath" },
    })
end

-- Legion Castle item: quests 6822/6743 pay tokens, 6742 pays Bone Sigils.
-- Axeros' Brooch is registered like Skua's registered quest does it: the
-- boss drops it while being killed for Legion Fiend Rider Slain, and the
-- loop then turns 6743 in for its 120 tokens instead of leaving the brooch
-- on the floor.
function M.legionCastle(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then return true end
    if not bot.inventory.owns("Legion Castle") then
        print("Legion Token (Legion Castle): skipped, Legion Castle not owned")
        return false
    end
    print("Legion Token: Legion Castle method")
    bot.drop.add("Axeros' Brooch")
    return farmQuests("Legion Castle", quant,
        { { id = 6822 }, { id = 6743 }, { id = 6742, prefer = "Bone Sigil" } },
        {
            { item = "Challenger Slain", qty = 12, map = "legionarena" },
            { item = "Legion Fiend Rider Slain", qty = 1,
                map = "legionarena", monster = "Legion Fiend Rider" },
            { item = "Undead Rider Defeated", qty = 1, map = "legionarena" },
        })
end

-- First Class Entertainment: no pet, and the boss is a full-party fight in
-- the cascade's eyes. The party only gathers in the public room, so this
-- joins the exact public area instead of the run's private room (as Skua's
-- publicRoom join does). In the Auto cascade it gives up when the room has
-- nobody (as Skua's cascade does); an explicit pick sets
-- opts.requireParty = false and farms anyway (as Skua's standalone does),
-- because waiting silently for strangers to show up reads as a hang.
function M.firstClassEntertainment(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then return true end
    if not JoinLegion.join() then return false end
    print("Legion Token: First Class Entertainment method")
    bot.travelExact("legionarena", "Boss", "Left")
    local function partySize()
        local count = 1
        for _ in pairs(engine.players() or {}) do count = count + 1 end
        return count
    end
    local need = opts.partySize or 4
    if partySize() < need then
        if opts.requireParty == false then
            print("Legion Token (First Class Entertainment): only " .. partySize()
                .. " of " .. need .. " players in legionarena, farming anyway")
        else
            local waited = 0
            while partySize() < need and waited < 10000 do
                waited = waited + bot.wait(500)
            end
            if partySize() < need then
                print("Legion Token (First Class Entertainment): only " .. partySize()
                    .. " of " .. need .. " players in legionarena, skipping")
                return false
            end
        end
    end
    return farmQuests("First Class Entertainment", quant, { 6743 }, {
        { item = "Axeros' Brooch", qty = 1, map = "legionarena", monster = "Legion Fiend Rider" },
    })
end

-- Dreadrock: the petless fallback. Slow (10 tokens a turn-in), like Skua's.
function M.dreadrock(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then return true end
    if not JoinLegion.join() then return false end
    print("Legion Token: Dreadrock method")
    buyFrom(216, "underworld", "Undead Champion")
    return farmQuests("Dreadrock", quant, { 4849 }, {
        { item = "Dreadrock Enemy Recruited", qty = 6, map = "dreadrock" },
    })
end

-- Entry

local METHODS = {
    { "Bright Paragon", M.brightParagon },
    { "Arcane Paragon", M.arcaneParagon },
    { "Spring Cleaning", M.shogunParagon },
    { "Festive Paragon", M.festiveParagon },
    { "Paragon Pet", M.paragonPet },
    { "Mounted Paragon", M.mountedParagon },
    { "Thanatos Paragon", M.thanatosParagon },
    { "Ascended Paragon", M.ascendedParagon },
    { "Dreadnaught Paragon", M.dreadnaughtParagon },
    { "Holiday Paragon", M.holidayParagon },
    { "Hardcore Paragon", M.hardcoreParagon },
    { "UW3017", M.uw3017 },
    { "Infernal Betrayal", M.infernalBetrayal },
    { "Legion Castle", M.legionCastle },
    { "First Class Entertainment", M.firstClassEntertainment },
    { "Dreadrock", M.dreadrock },
}

local function methodByName(name)
    for _, entry in ipairs(METHODS) do
        if entry[1] == name then return entry[2] end
    end
    return nil
end

local function main(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    local held = tokens()
    if held >= quant then
        print("Legion Token: already holding " .. held .. " (target " .. quant .. ")")
        return true
    end
    bot.inventory.ensureBank()
    local banked = bot.inventory.count(TOKEN, "bank")
    if banked > 0 then
        print("Legion Token: withdrawing " .. banked .. " Legion Token from the bank")
        Shared.withdrawBank(TOKEN)
        held = tokens()
        if held >= quant then
            print("Legion Token: already holding " .. held .. " (target " .. quant .. ")")
            return true
        end
    end
    print("Legion Token: farming to " .. quant .. " (holding " .. held .. ")")
    if not JoinLegion.join() then
        print("Legion Token: join the Legion first (see above), then run this again")
        return false
    end
    local methodName = opts.method or input("Method", "Auto")
    if methodName == "Auto" then
        for _, entry in ipairs(METHODS) do
            bot.wait(0)
            if entry[2](quant, opts) then break end
        end
    else
        local method = methodByName(methodName)
        if not method then
            print("Legion Token: unknown Method: " .. tostring(methodName))
            return false
        end
        print("Legion Token: " .. methodName .. " method selected")
        -- Picking a method outright is the standalone script: farm it as
        -- picked instead of the cascade's party give-up (First Class
        -- Entertainment is the only method that reads this).
        opts.requireParty = false
        method(quant, opts)
    end
    local done = tokens() >= quant
    print("Legion Token: " .. tokens() .. "/" .. quant .. (done and " reached" or " not reached"))
    return done
end

M.main = main

if IS_MAIN then
    main()
end

return M
