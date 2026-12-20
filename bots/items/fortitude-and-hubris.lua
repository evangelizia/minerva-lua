--- name: Fortitude + Hubris
--- keywords: fortitude and hubris, fortitude + hubris, hubris, fortitude, dual wield, spellsword

-- Fortitude + Hubris, ported from Other/Weapons/
-- FortitudeAndHubris.cs: the trials 6593-6606 (slot 285) build
-- Hubris and Fortitude, then Dual Wielding (6606) turns both
-- singles in for the combined weapon Awescended needs. Trigoras
-- throws the avatar back to Enter on every kill, so the hunt
-- jumps back to r4a each pass, the way Dragon of Time does it.
--
-- Not ported, matching the other ports: Skua's class swaps (the
-- Hubris shard hunt is a farm-class check and Trigoras a solo
-- check there; bring a suitable class here), and selling
-- Zorbak's Secret G-Rave Key after Be Ebil (it is banked
-- instead, so the bag stays clear without spending it).

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "FortitudeAndHubris"
local COMBINED = "Fortitude + Hubris"

local Shared = require("lib.shared")
local Class = require("lib.class")
local Leveling = require("bots.farm.leveling")

local DROPS = {
    "Zorbak's Secret G-Rave Key", "Sword's Cost",
    "Shards of the Sword", "Hubris's Final Blade Shard",
    "Hubris' Magic Essence", "Hubris", "Fortitude's Blade Shards",
    "Fortitude's Magic Essence", "Fortitude", "Fortitude + Hubris",
}

local function killTrigoras(item)
    bot.drop.add(item)
    while bot.inventory.count(item) < 1 do
        local arrived = bot.travel("trigoras", "r4a", "Left")
        if arrived == false then
            return false, "could not reach trigoras r4a"
        end
        bot.checkpoint()
        local result = bot.kill("Trigoras", { timeout = 120000 })
        bot.drop.pickup({ item })
        if result ~= "killed" then bot.wait(500) end
    end
    bot.checkpoint(nil)
    return true
end

local function runQuest(id, steps)
    local ok, err = Class.runQuest(id, steps)
    if not ok then return false, err end
    return true
end

local function acquire()
    if bot.inventory.owns(COMBINED) then
        print(LABEL .. ": already owned")
        return true
    end
    bot.drop.add(DROPS)

    local ok, err = runQuest(6593, {
        { map = "stalagbite", monster = "Balboa",
            item = "Super Specific Rock", qty = 1 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6594, {
        { map = "pines", monster = "Red Shell Turtle",
            item = "Turtle Shell", qty = 1 },
        { map = "pines", monster = "Pine Grizzly",
            item = "Coffee Beans of Awakeness", qty = 1 },
        { map = "pines", monster = "Pine Troll",
            item = "String Fibers", qty = 5 },
        { map = "tavern", collect = {
            { send = 6114, item = "Necklace of the Sleepful", qty = 1 } } },
    })
    if not ok then return false, err end

    ok, err = runQuest(6595, {
        { map = "river", monster = "Kuro",
            item = "Pisces Shield Pieces", qty = 20 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6596, {
        { map = "maul", collect = {
            { send = 6116, item = "Ebil Disk", qty = 1 } } },
        { map = "maul", monster = "Creature Creation",
            item = "Ebil Limbs", qty = 5 },
    })
    if not ok then return false, err end
    if bot.inventory.count("Zorbak's Secret G-Rave Key") > 0 then
        bot.inventory.bankDeposit("Zorbak's Secret G-Rave Key")
    end

    if not Leveling.farm(45) then
        return false, "level did not reach 45"
    end

    ok, err = runQuest(6598, {
        { map = "shadowrealm", monster = "Shadow Lord",
            item = "ENED+D Lance", qty = 1 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6599, {
        { map = "dragontown", monster = "Chaos Fluffy",
            item = "Time Traveled Sword", qty = 1 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6600, {
        { map = "david", collect = {
            { send = 6115, item = "Sword Relic", qty = 1 } } },
        { map = "mountfrost", monster = "Snow Golem",
            item = "Golems Defeated", qty = 20 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6601, {
        { map = "northpointe", monster = "Wyvern",
            item = "Soul of the Sword", qty = 1 },
    })
    if not ok then return false, err end

    ok, err = runQuest(6602, {
        { run = function()
            return Shared.buyAndWait(1653, "museum", "Sword's Cost")
        end },
    })
    if not ok then return false, err end

    ok, err = runQuest(6603, {
        { map = "razorclaw", monster = "Enraged Razorclaw",
            item = "Shards of the Sword", qty = 30 },
    })
    if not ok then return false, err end

    if not bot.inventory.owns("Hubris") then
        ok, err = runQuest(6604, {
            { map = "doomwood", cell = "r6a", pad = "Right",
                monster = "Doomwood Ectomancer",
                item = "Hubris's Final Blade Shard", qty = 1 },
            { run = function() bot.wait(2500) return true end },
            { run = function() return killTrigoras("Hubris' Handle") end },
            { map = "styx", monster = "Styx Hydra",
                item = "Hubris' Magic Essence", qty = 50 },
        })
        if not ok then return false, err end
        if not Shared.waitFor("Hubris", 1, { timeout = 10000 }) then
            return false, "Hubris did not arrive after quest 6604"
        end
    end

    if not bot.inventory.owns("Fortitude") then
        ok, err = runQuest(6605, {
            { map = "iceplane", monster = "Enfield",
                item = "Fortitude's Handle", qty = 1 },
            { run = function() return Shared.updateChain(4616) end },
            { map = "mummies", monster = "Mummy",
                item = "Fortitude's Blade Shards", qty = 100 },
            { map = "banished", monster = "Desterrat Moya",
                item = "Fortitude's Magic Essence", qty = 50 },
        })
        if not ok then return false, err end
        if not Shared.waitFor("Fortitude", 1, { timeout = 10000 }) then
            return false, "Fortitude did not arrive after quest 6605"
        end
    end

    if not bot.inventory.owns(COMBINED) then
        ok, err = Shared.ensureBag("Hubris")
        if not ok then return false, err end
        ok, err = Shared.ensureBag("Fortitude")
        if not ok then return false, err end
        ok, err = runQuest(6606, {
            { map = "skytower", monster = "Aspect of Good",
                item = "Aspect of Good", qty = 1 },
            { map = "skytower", monster = "Aspect of Evil",
                item = "Aspect of Evil", qty = 1 },
        })
        if not ok then return false, err end
        if not Shared.waitFor(COMBINED, 1, { timeout = 10000 }) then
            return false, COMBINED .. " did not arrive after quest 6606"
        end
    end

    print(LABEL .. ": acquired")
    return true
end

M.getFortitudeAndHubris = acquire
M.acquire = acquire

function M.main()
    local ok, err = acquire()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
        print(LABEL .. ": not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
