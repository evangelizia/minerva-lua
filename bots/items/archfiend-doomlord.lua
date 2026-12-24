--- name: Enough Doom for an Archfiend
--- keywords: enough doom, enough doom for an archfiend, archfiend doomlord, doomlord, afdl, 5260
--- select[Boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90

-- Enough DOOM for an Archfiend (quest 5260), ported from Skua's
-- Nation/AFDL/EnoughDOOMforanArchfiend: farm every turn-in, then
-- turn 5260 in for the ArchFiend DoomLord. Accepting needs the
-- four Nulgath Demands Work pieces owned (Mask, Cloak, Locks,
-- Doomblade); the turn-in eats Blood Gem x10, Living Star
-- Essence x100, Essence Potion x5, Archfiend's Favor x5000,
-- Undead Essence x1000, Unidentified 35, Essence of Nulgath
-- x100, Essence of Klunk, Chaorruption Essence x75 and Aelita's
-- Emerald. Materials come from the Nation modules (NDW pieces
-- and Uni35, Supplies for gems and essence, the Favor hunt);
-- Skua's class swaps (Solo for Klunk) are not ported, as in the
-- other Nation ports. Fights with the equipped class.

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "EnoughDoom"
local Shared = require("lib.shared")
local Supplies = require("bots.farm.nation.supplies")
local Uni13 = require("bots.farm.nation.unidentified-13")
local NDW = require("bots.farm.nation.nulgath-demands-work")
local Favor = require("bots.farm.nation.archfiends-favor")

local QUEST = 5260
local DOOMLORD = "ArchFiend DoomLord"

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function ensureBagged(item, qty)
    if bot.inventory.count(item) >= qty then return true end
    local ok = Shared.ensureBag(item, qty)
    if ok and bot.inventory.count(item) >= qty then return true end
    return false, "could not draw " .. item .. " x" .. qty .. " into the bag"
end

local function buy(item, shopId, map, qty)
    if bot.inventory.count(item) >= qty then return true end
    local ok, err = bot.shop(shopId, map):buy(item, qty)
    if not ok then return false, tostring(err) end
    if not Shared.waitFor(item, qty, { timeout = 10000 }) then
        return false, item .. " did not arrive after buying it"
    end
    return true
end

local function ensurePiece(item, boss)
    print(LABEL .. ": ensuring " .. item)
    local bagged = ensureBagged(item, 1)
    if bagged then return true end
    local ok, err = NDW.quest(item, 1, boss)
    if not ok then return false, err end
    local bagged2, bagErr = ensureBagged(item, 1)
    if not bagged2 then return false, bagErr end
    return true
end

local function ensureUni35(boss)
    if bot.inventory.count("Unidentified 35") >= 1 then return true end
    print(LABEL .. ": farming Unidentified 35")
    local ok, err = NDW.quest("Unidentified 35", 1, boss)
    if not ok then return false, err end
    if bot.inventory.count("Unidentified 35") < 1 then
        return false, "Unidentified 35 did not reach the bag"
    end
    return true
end

function M.main()
    local boss = input("Boss", "Escherion")
    if bot.inventory.owns(DOOMLORD) then
        print(LABEL .. ": already own " .. DOOMLORD)
        return true
    end
    if engine.player.level == nil or engine.player.level < 75 then
        print(LABEL .. ": quest " .. QUEST .. " needs level 75 (holding "
            .. tostring(engine.player.level) .. ")")
        return false
    end

    bot.drop.add(NDW.ITEMS)
    bot.drop.add({
        DOOMLORD, "Blood Gem of the Archfiend", "Essence of Nulgath",
        "Undead Essence", "Unidentified 35", "Chaorruption Essence",
        "Living Star Essence", "Essence of Klunk", "Archfiend's Favor",
    })

    local function step(ok, err)
        if not ok then print(LABEL .. ": " .. tostring(err)) end
        return ok
    end

    if not step(Uni13.farmUni13(1, { boss = boss })) then return false end
    if not step(Favor.farm(1)) then return false end

    for _, piece in ipairs(NDW.ITEMS) do
        local ok, err = ensurePiece(piece, boss)
        if not step(ok, err) then return false end
    end

    if not step(ensureUni35(boss)) then return false end
    if not step(Supplies.ensureMaterial("Blood Gem of the Archfiend", 10, boss)) then
        return false
    end
    if not step(Supplies.ensureMaterial("Essence of Nulgath", 100, boss)) then
        return false
    end

    print(LABEL .. ": farming Undead Essence x1000 in battleunderb")
    local undeadOk, undeadErr = Shared.huntItem("battleunderb",
        { monster = "Skeleton Fighter", item = "Undead Essence", qty = 1000 })
    if not step(undeadOk, undeadErr) then return false end

    local q, qErr = Shared.acceptQuest(QUEST)
    if not q then
        print(LABEL .. ": quest " .. QUEST .. " did not accept: " .. tostring(qErr))
        return false
    end

    print(LABEL .. ": farming Chaorruption Essence x75 in orecavern")
    local chaorOk, chaorErr = Shared.huntItem("orecavern",
        { monster = "Chaorrupted Good Soldier", item = "Chaorruption Essence", qty = 75 },
        { quest = q })
    if not step(chaorOk, chaorErr) then return false end

    print(LABEL .. ": farming Living Star Essence x100 in starsinc")
    local starOk, starErr = Shared.huntItem("starsinc",
        { monster = "Living Star", item = "Living Star Essence", qty = 100 },
        { quest = q })
    if not step(starOk, starErr) then return false end

    if not step(buy("Aelita's Emerald", 16, "yulgar", 1)) then return false end
    if not step(buy("Essence Potion", 2115, "alchemyacademy", 5)) then
        return false
    end

    if not step(Favor.farm(5000)) then return false end

    print(LABEL .. ": hunting Klunk for Essence of Klunk")
    local klunkOk, klunkErr = Shared.huntItem("evilwardage",
        { monster = "Klunk", item = "Essence of Klunk", qty = 1 }, { quest = q })
    if not step(klunkOk, klunkErr) then return false end

    -- Turn-in items in equipped slots are refused; pieces and
    -- materials above are drawn into the bag, but a worn copy of
    -- a turn-in name would still block the turn-in.
    for _, item in ipairs({
        "Blood Gem of the Archfiend", "Essence of Nulgath", "Undead Essence",
        "Unidentified 35", "Chaorruption Essence", "Living Star Essence",
        "Essence of Klunk",
    }) do
        if bot.inventory.count(item, "equipped") > 0 then
            local ok, err = bot.inventory.unequip(item)
            if not ok then
                print(LABEL .. ": could not unequip " .. item .. ": " .. tostring(err))
                return false
            end
        end
    end

    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        print(LABEL .. ": quest " .. QUEST .. " turn-in failed: " .. tostring(turnErr))
        return false
    end
    if not Shared.waitFor(DOOMLORD, 1, { timeout = 10000 }) then
        print(LABEL .. ": " .. DOOMLORD .. " did not arrive after turn-in")
        return false
    end
    print(LABEL .. ": done, " .. DOOMLORD .. " in the bag")
    return true
end

if IS_MAIN then
    M.main()
end

return M
