--- name: Legion Token
--- keywords: legion, token, dage, undead legion, paragon

-- Legion Token farm: a port of CoreLegion.FarmLegionToken from the Skua
-- scripts. main() runs the cascade in Skua's order -- each method gates on
-- its pet, then loops its registered quest(s): hunt the turn-in items,
-- turn in for Legion Tokens -- until the bag holds quant tokens (default
-- 40000). Every method also works on its own through the module table.
--
-- Skua equips a Farm or Solo class per method; Minerva has no class slots,
-- so name them in opts ({ farmClass = "...", soloClass = "..." }) or the
-- equipped class stays as it is.
-- Joining the Legion needs quest 792 turned in with 200 Combat Trophy from
-- the Bludrut Brawl PvP farm, which is not ported: hold the trophies first
-- and this script does the rest of the joining for you.

local IS_MAIN = bot.isMain()

local M = {}
local DEFAULT_QUANT = 40000
local TOKEN = "Legion Token"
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

local function tokens()
    return bagQty(TOKEN)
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

local function equipClass(kind, opts)
    local name = opts and opts[kind .. "Class"]
    if not name then return end
    if lower(engine.player.class) == lower(name) then return end
    if not owns(name) then
        print("Legion Token: " .. kind .. " class not owned: " .. name
            .. " (keeping the equipped class)")
        return
    end
    local ok, err = pcall(bot.inventory.equip, name)
    if not ok then
        print("Legion Token: could not equip " .. name .. ": " .. tostring(err))
    end
end

-- Quests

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
        print("Legion Token: quest " .. id .. " did not accept: " .. tostring(err))
    end
    return ok
end

local function turninReady(q)
    local data = q.data()
    if not data or not data.turnin then return false end
    local equipped = {}
    for _, row in pairs(engine.inventory.equipped or {}) do
        equipped[row.item_id] = true
    end
    for _, need in ipairs(data.turnin) do
        local have = engine.inventory.items[need.item]
        if not have or (have.qty or 0) < need.qty or equipped[need.item] then
            return false
        end
    end
    return true
end

-- The reward a turn-in picks. `prefer` names the choice to take when the
-- quest offers one; a guaranteed (itemsS) prefer still needs some choice
-- picked when itemsC exists.
local function rewardPick(q, prefer)
    local data = q.data()
    local rewards = data and data.reward_items or {}
    local choices = rewards.itemsC or {}
    if prefer then
        for _, row in ipairs(choices) do
            if lower(row.name) == lower(prefer) then return row.name end
        end
        for _, row in ipairs(rewards.itemsS or {}) do
            if lower(row.name) == lower(prefer) then
                if #choices > 0 then return choices[1].name end
                return nil
            end
        end
        if #choices > 0 then
            return nil, prefer .. " is not a reward choice of quest " .. q.id
        end
        return nil
    end
    if #choices > 0 then return choices[1].name end
    return nil
end

-- Turns one ready quest in and re-accepts it for the next round.
local function turnInQuest(id, prefer)
    local q = bot.quest(id)
    if q.status() ~= "accepted" or not turninReady(q) then return false end
    local choice, err = rewardPick(q, prefer)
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

local checkpointArea

local function huntReq(req)
    local ok, err = bot.hunt(req.item, req.qty,
        { map = req.map, monster = req.monster, timeout = req.timeout })
    if not ok then
        print("Legion Token: hunt " .. tostring(req.item) .. " failed: " .. tostring(err))
    end
    local area = engine.player.area
    if area and area ~= checkpointArea then
        checkpointArea = area
        bot.checkpoint()
    end
    return ok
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
        for _, req in ipairs(reqs) do
            if tokens() >= quant then break end
            huntReq(req)
            for _, spec in ipairs(accepted) do
                if turnInQuest(spec.id, spec.prefer) then turned = turned + 1 end
            end
        end
        if tokens() >= quant then break end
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
    if owns(name) then return true end
    local ok, err = bot.shop(shopId, map):buy(name)
    if not ok then
        print("Legion Token: could not buy " .. name .. ": " .. tostring(err))
        return false
    end
    engine.waitUntil(function() return owns(name) end, 5000)
    return owns(name)
end

-- Joining the Legion (quests 789-793), the way CoreLegion.JoinLegion runs
-- them, minus the Bludrut PvP trophy farm.
local function joinLegion(opts)
    if completedBefore(793) then return true end
    print("Legion Token: not in the Legion yet, joining first")

    if not completedBefore(792) then
        ensureBank()
        local trophies = bagQty("Combat Trophy") + bankQty("Combat Trophy")
        if trophies < 200 then
            print("Legion Token: quest 792 (Player vs Power) needs 200 Combat Trophy"
                .. " from the Bludrut Brawl PvP farm; you have " .. trophies
                .. ". Farm those first, then run this again.")
            return false
        end
    end

    if not buyFrom(215, "underworld", "Undead Warrior") then return false end

    local function step(id, kind, hunts)
        if completedBefore(id) then return true end
        equipClass(kind, opts)
        if not acceptQuest(id) then return false end
        for _, req in ipairs(hunts) do
            if not huntReq(req) then return false end
        end
        local ok, err = bot.quest(id).turnIn()
        if not ok then
            print("Legion Token: quest " .. id .. " turn-in failed: " .. tostring(err))
            return false
        end
        return true
    end

    if not step(789, "solo", {
        { item = "Black Knight's Eternal Contract", qty = 1,
          map = "greenguardwest", monster = "Black Knight" },
    }) then return false end

    if not step(790, "farm", {
        { item = "Chaos Drow slain", qty = 1, map = "dwarfhold", monster = "Chaos Drow" },
        { item = "Skeletal Soldier slain", qty = 1,
          map = "swordhavenundead", monster = "Skeletal Soldier" },
        { item = "Fishman Soldier slain", qty = 1, map = "pirates", monster = "Fishman Soldier" },
        { item = "Dwakel Soldier slain", qty = 1,
          map = "willowcreek", monster = "Dwakel Soldier" },
    }) then return false end

    if not step(791, "solo", {
        { item = "Ravaged Champion Soul", qty = 80,
          map = "battleunderb", monster = "Undead Champion" },
    }) then return false end

    if not completedBefore(792) then
        equipClass("solo", opts)
        if owns("Undead Warrior") then
            local ok, err = pcall(bot.inventory.equip, "Undead Warrior")
            if not ok then
                print("Legion Token: could not equip Undead Warrior: " .. tostring(err))
            end
        end
        if bagQty("Combat Trophy") < 200 then
            bot.inventory.bankWithdraw("Combat Trophy")
        end
        if not acceptQuest(792) then return false end
        local ok, err = bot.quest(792).turnIn()
        if not ok then
            print("Legion Token: quest 792 turn-in failed: " .. tostring(err))
            return false
        end
    end

    if not step(793, "farm", {
        { item = "King's Guard Slain", qty = 25,
          map = "prison", monster = "King Alteon's Knight" },
    }) then return false end

    if not buyFrom(216, "underworld", "Undead Champion") then
        print("Legion Token: Undead Champion not bought; the Dreadrock method needs it")
    end
    print("Legion Token: joined the Legion")
    return true
end

-- Methods

local function petMethod(label, pet, kind, specs, reqs, drops, joins)
    return function(quant, opts)
        quant = quant or DEFAULT_QUANT
        opts = opts or {}
        if tokens() >= quant then return true end
        if not owns(pet) then
            print("Legion Token (" .. label .. "): skipped, " .. pet .. " not owned")
            return false
        end
        if joins and not joinLegion(opts) then return false end
        print("Legion Token: " .. label .. " method (" .. pet .. ")")
        equipClass(kind, opts)
        if drops then
            for _, drop in ipairs(drops) do bot.drop.add(drop) end
        end
        return farmQuests(label, quant, specs, reqs)
    end
end

M.brightParagon = petMethod("Bright Paragon", "Bright Paragon Pet", "farm",
    { 4704, 4703 },
    {
        { item = "Badge of Loyalty", qty = 10, map = "brightfortress" },
        { item = "Badge of Corruption", qty = 8, map = "brightfortress" },
        { item = "Twisted Light Token", qty = 6, map = "brightfortress" },
        { item = "Dark Heart", qty = 10, map = "brightfortress" },
    },
    { "Legion Token Pile" }, true)

M.arcaneParagon = petMethod("Arcane Paragon", "Arcane Paragon Pet", "farm",
    { 4896 },
    {
        { item = "Granite Dracolich Soul", qty = 4, map = "dragonheart", monster = "Granite Dracolich" },
        { item = "Tempest Dracolich Soul", qty = 4, map = "dragonheart", monster = "Tempest Dracolich" },
        { item = "Inferno Dracolich Soul", qty = 4, map = "dragonheart", monster = "Inferno Dracolich" },
        { item = "Deluge Dracolich Soul", qty = 4, map = "dragonheart", monster = "Deluge Dracolich" },
    },
    nil, true)

M.festiveParagon = petMethod("Festive Paragon", "Festive Paragon Dracolich Rider", "farm",
    { 3968, 3969 },
    {
        { item = "Frost Heart", qty = 10, map = "frozenruins" },
        { item = "Light", qty = 6, map = "frozenruins" },
        { item = "Pail of Water", qty = 6, map = "frozenruins" },
        { item = "Blanket", qty = 6, map = "frozenruins" },
    },
    nil, true)

M.mountedParagon = petMethod("Mounted Paragon", "Mounted Paragon Pet", "farm",
    { 5604 },
    {
        { item = "Giant Coal Lump", qty = 10, map = "frozentower", monster = "Ice Wolf" },
        { item = "Small Coal Lump", qty = 8, map = "frozentower", monster = "Ice Wolf" },
    },
    nil, true)

M.thanatosParagon = petMethod("Thanatos Paragon", "Thanatos Paragon Pet", "farm",
    { 4100 },
    {
        { item = "Elemental Dragon Soul", qty = 20, map = "dragonheart", monster = "Zombie Dragon" },
    },
    nil, true)

M.ascendedParagon = petMethod("Ascended Paragon", "Ascended Paragon Pet", "farm",
    { 2747 },
    {
        { item = "Lord Brentan's Regal Blade", qty = 1, map = "tournament", monster = "Lord Brentan" },
        { item = "Roderick's Chaotic Bane", qty = 1, map = "tournament", monster = "Roderick" },
        { item = "Knight of Thorns' Sword", qty = 1, map = "tournament", monster = "Knight of Thorns" },
        { item = "Platinum of Johann Wryce", qty = 1, map = "tournament", monster = "Johann Wryce" },
        { item = "Khai Khaldun's Scimitar", qty = 1, map = "tournament", monster = "Khai Khaldun" },
    },
    nil, true)

M.dreadnaughtParagon = petMethod("Dreadnaught Paragon", "Paragon Dreadnaught Pet", "farm",
    { 5740, 5741 },
    {
        { item = "Stolen Guard", qty = 5, map = "laken", monster = "Augmented Guard" },
        { item = "Stolen Dog", qty = 6, map = "laken", monster = "Cyborg Dog" },
        { item = "Taken Axe", qty = 10, map = "laken", monster = "Mad Scientist" },
    },
    { "Circuit Board", "Blueprints" }, false)

M.holidayParagon = petMethod("Holiday Paragon", "Holiday Paragon Pet", "farm",
    { 3256 },
    {
        { item = "Spirit of Loyalty", qty = 6, map = "prison", monster = "King Alteon's Knight" },
        { item = "Spirit of Love", qty = 6, map = "battlewedding", monster = "Silver Knight" },
        { item = "Spirit of Good Will", qty = 6, map = "lycan", monster = "Lycan Knight" },
    },
    nil, true)

M.uw3017 = petMethod("UW3017", "UW3017 Pet", "farm",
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
        if owns(row.pet) then found = row break end
    end
    if not found then
        print("Legion Token (Spring Cleaning): skipped, no listed paragon pet owned")
        return false
    end
    print("Legion Token: Spring Cleaning method (pet item " .. found.pet .. ")")
    equipClass("farm", opts)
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
    if not owns(11260) then
        print("Legion Token (Paragon Pet): skipped, Paragon Pet (item 11260) not owned")
        return false
    end
    if not joinLegion(opts) then return false end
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
    if not owns("Hardcore Paragon Pet") then
        print("Legion Token (Hardcore Paragon): skipped, Hardcore Paragon Pet not owned")
        return false
    end
    print("Legion Token: Hardcore Paragon method")
    equipClass("solo", opts)
    local daily = bot.quest(3394)
    daily.ensureKnown()
    if daily.status() ~= "completed" and acceptQuest(3394) then
        huntReq({ item = "Chaorrupted Dark Fire", qty = 20,
            map = "chaosboss", monster = "Ultra Chaos Warlord" })
        turnInQuest(3394, TOKEN)
    end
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
    if not owns("Infernal Caladbolg") then
        print("Legion Token (Infernal Betrayal): skipped, Infernal Caladbolg not owned")
        return false
    end
    if not joinLegion(opts) then return false end
    print("Legion Token: Infernal Legion Betrayal method")
    equipClass("farm", opts)
    local specs = { { id = 3722 } }
    if owns("Shogun Paragon Pet") then specs[#specs + 1] = { id = 5755 } end
    return farmQuests("Infernal Betrayal", quant, specs, {
        { item = "Betrayer Extinguished", qty = 5, map = "fotia", monster = "Fotia Elemental" },
        { item = "Fiend Felled", qty = 2, map = "evilwardage", monster = "Dreadfiend of Nulgath" },
    })
end

-- Legion Castle item: quests 6822/6743 pay tokens, 6742 pays Bone Sigils.
function M.legionCastle(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then return true end
    if not owns("Legion Castle") then
        print("Legion Token (Legion Castle): skipped, Legion Castle not owned")
        return false
    end
    print("Legion Token: Legion Castle method")
    return farmQuests("Legion Castle", quant,
        { { id = 6822 }, { id = 6743 }, { id = 6742, prefer = "Bone Sigil" } },
        {
            { item = "Challenger Slain", qty = 12, map = "legionarena" },
            { item = "Legion Fiend Rider Slain", qty = 1,
                map = "legionarena", monster = "Legion Fiend Rider" },
            { item = "Undead Rider Defeated", qty = 1, map = "legionarena" },
        })
end

-- First Class Entertainment: no pet, but the boss only pays out in a full
-- party. The cascade gives up when the room has nobody (as Skua's does);
-- pass { waitForParty = true } to wait for people instead.
function M.firstClassEntertainment(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then return true end
    if not joinLegion(opts) then return false end
    print("Legion Token: First Class Entertainment method")
    equipClass("solo", opts)
    bot.travelExact("legionarena", "Boss", "Left")
    local function partySize()
        local count = 1
        for _ in pairs(engine.players() or {}) do count = count + 1 end
        return count
    end
    local need = opts.partySize or 4
    if partySize() < need then
        if opts.waitForParty then
            while partySize() < need do bot.wait(500) end
        else
            engine.waitUntil(function() return partySize() >= need end, 10000)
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
    if not joinLegion(opts) then return false end
    print("Legion Token: Dreadrock method")
    buyFrom(216, "underworld", "Undead Champion")
    equipClass("farm", opts)
    return farmQuests("Dreadrock", quant, { 4849 }, {
        { item = "Dreadrock Enemy Recruited", qty = 6, map = "dreadrock" },
    })
end

-- Entry

local function main(quant, opts)
    quant = quant or DEFAULT_QUANT
    opts = opts or {}
    if tokens() >= quant then
        print("Legion Token: already holding " .. tokens() .. " (target " .. quant .. ")")
        return true
    end
    ensureBank()
    if bankQty(TOKEN) > 0 then
        print("Legion Token: withdrawing " .. bankQty(TOKEN) .. " Legion Token from the bank")
        bot.inventory.bankWithdraw(TOKEN)
        engine.waitUntil(function() return bankQty(TOKEN) == 0 end, 5000)
    end
    if tokens() >= quant then
        print("Legion Token: already holding " .. tokens() .. " (target " .. quant .. ")")
        return true
    end
    print("Legion Token: farming to " .. quant .. " (holding " .. tokens() .. ")")
    if not joinLegion(opts) then
        print("Legion Token: join the Legion first (see above), then run this again")
        return false
    end
    local methods = {
        M.brightParagon, M.arcaneParagon, M.shogunParagon, M.festiveParagon,
        M.paragonPet, M.mountedParagon, M.thanatosParagon, M.ascendedParagon,
        M.dreadnaughtParagon, M.holidayParagon, M.hardcoreParagon, M.uw3017,
        M.infernalBetrayal, M.legionCastle, M.firstClassEntertainment, M.dreadrock,
    }
    for _, method in ipairs(methods) do
        if tokens() >= quant then break end
        if method(quant, opts) then break end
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
