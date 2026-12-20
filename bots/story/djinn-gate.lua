--- name: Djinn Gate Story
--- keywords: story, djinn gate, djinngate, armor of zular, zular, gedoz, keys, smoke flame mist

-- Djinn Gate story, ported from Story/DjinnGate.cs: the five
-- fragment quests 6153-6157 (slot 260), Potent Mana (6158),
-- Break the Seal (6159), Armor of Zular (6160), Gedoz (6161),
-- Quest for Resources (6162), then the twelve Keys 7301-7312
-- (slot 340). The fragment items and essences are banked after
-- each fragment quest and at the end, the way Skua banks them;
-- Armor of Zular is the piece Awescended turns in.
--
-- Not ported, matching the other ports: Skua's class swaps and
-- GearStore saves around the mana hunts (fights use the equipped
-- class), and its JoinSWF to the Chiral Valley mobius file (the
-- travel join places Slugfit and Cyclops Warlord the same way).

local IS_MAIN = bot.isMain()

local M = {}
local LABEL = "DjinnGate"

local Shared = require("lib.shared")
local Class = require("lib.class")

local DROPS = {
    "Armor of Zular", "Djinn's Essence", "Unseen Essence",
    "Fangs of the Lion", "Claws of the Daeva", "Light of the Serpent",
    "Pike of the Shimmering Sands", "Reavers of the Gilded Sun",
}

local function bankDrops()
    for _, name in ipairs(DROPS) do
        if bot.inventory.count(name) > 0 then
            bot.inventory.bankDeposit(name)
        end
    end
end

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

local function mobiusFragments()
    if bot.inventory.count("Fragment 1") >= 1
        and bot.inventory.count("Fragment 4") >= 1 then
        return true
    end
    local ok, err = Shared.huntInCell("mobius", "Slugfit", "Bottom",
        "Slugfit", "Fragment 1", 1, { timeout = false })
    if not ok then return false, err end
    return Shared.huntInCell("mobius", "Slugfit", "Bottom",
        "Cyclops Warlord", "Fragment 4", 1, { timeout = false })
end

local function runQuest(id, steps)
    local ok, err = Class.runQuest(id, steps)
    if not ok then return false, err end
    return true
end

local function cell(map, cellName, pad, monster, item)
    return { map = map, cell = cellName, pad = pad,
        monster = monster, item = item, qty = 1 }
end

local function hunt(map, monster, item, qty)
    return { map = map, monster = monster, item = item, qty = qty or 1 }
end

local KEYS = {
    { 7301, "AshfallCamp", "Smoldur", "The Key of Smoke" },
    { 7302, "LavaRun", "Phedra", "The Key of Flame" },
    { 7303, "Marsh", "Dark Witch", "The Key of Mist" },
    { 7304, "AirStorm", "Energy Tornado", "The Key of Air" },
    { 7305, "DragonPlane", "Moganth", "The Key of Earth" },
    { 7306, "MountainPath", "Balboa", "The Key of Stone" },
    { 7307, "Natatorium", "Marianus", "The Key of Water" },
    { 7308, "IcePlane", "Frostblade", "The Key of Ice" },
    { 7309, "Pyramid", "Mummy", "The Key of Sand" },
    { 7310, "DreadSpace", "Dread Space", "The Key of Metal" },
    { 7311, "ShadowVault", "Ancient Doomknight", "The Key of Shadow" },
    { 7312, "CelestialArenaD", "Queen of Hope", "The Key of Light" },
}

local function run()
    if Shared.chainCompleted(bot.quest(7312))
        and Shared.chainCompleted(bot.quest(6161)) then
        print(LABEL .. ": already complete")
        return true
    end
    bot.drop.add(DROPS)

    local fragmentQuests = {
        { 6153, {
            { run = mobiusFragments },
            cell("faerie", "TopRock", "Left", nil, "Fragment 2"),
            cell("faerie", "Side4", "Right", nil, "Fragment 3"),
            cell("cornelis", "Side1", "Left", nil, "Fragment 5"),
        } },
        { 6154, {
            cell("arcangrove", "Left", "Left", nil, "Fragment 6"),
            cell("cloister", "r8", "Left", nil, "Fragment 7"),
            cell("gilead", "Fail", "Right", "Bubblin", "Fragment 8"),
            cell("natatorium", "r3", "Left", "Merdraconian", "Fragment 9"),
            cell("mafic", "r2", "Left", nil, "Fragment 10"),
        } },
        { 6155, {
            cell("mythsong", "Hill", "Right", nil, "Fragment 11"),
            hunt("palooza", "Rock Lobster", "Fragment 12"),
            hunt("palooza", "Stinger", "Fragment 13"),
            hunt("beehive", "Killer Queen Bee", "Fragment 14"),
            hunt("palooza", "Mozard", "Fragment 15"),
        } },
        { 6156, {
            cell("forestchaos", "Boss", "Left", nil, "Fragment 16"),
            cell("guru", "Field2", "Left", nil, "Fragment 17"),
            cell("marsh", "Forest3", "Left", "Dark Witch", "Fragment 18"),
            cell("marsh", "Forest3", "Left", "Spider", "Fragment 19"),
            cell("marsh2", "End", "Left", "Soulseeker", "Fragment 20"),
        } },
        { 6157, {
            cell("pirates", "End", "Left", "Shark Bait", "Fragment 21"),
            cell("pirates", "End", "Left", "Fishwing", "Fragment 25"),
            cell("yokairiver", "r2", "Left", "Kappa Ninja", "Fragment 22"),
            cell("bamboo", "Enter", "Spawn", nil, "Fragment 23"),
            cell("yokaiwar", "War2", "Left", "Samurai Nopperabo",
                "Fragment 24"),
        } },
    }
    for _, quest in ipairs(fragmentQuests) do
        local ok, err = runQuest(quest[1], quest[2])
        if not ok then return false, err end
        bankDrops()
    end

    local ok, err = runQuest(6158, {
        hunt("doomkitten", "DoomKitten", "Potent Doomkitten Mana"),
        cell("bloodtitan", "Ultra", "Left", nil, "Potent Blood Titan Mana"),
        { run = function() return killTrigoras("Potent Trigoras Mana") end },
        cell("phoenixrise", "r8", "Left", nil, "Potent Cinderclaw Mana"),
        cell("thevoid", "r16", "Left", nil, "Potent Reaper Mana"),
    })
    if not ok then return false, err end

    ok, err = runQuest(6159, {
        { map = "djinngate", collect = {
            { send = 5571, item = "Seal Broken", qty = 5 } } },
    })
    if not ok then return false, err end

    ok, err = runQuest(6160, {
        hunt("djinngate", "Harpy", "Djinn's Essence", 100),
    })
    if not ok then return false, err end

    ok, err = runQuest(6161, {
        hunt("djinngate", "Gedoz", "Gedoz the Malignant Defeated"),
    })
    if not ok then return false, err end

    ok, err = runQuest(6162, {
        hunt("djinngate", "Harpy", "Potent Harpy Mana", 2),
        hunt("djinngate", "Lamia", "Potent Lamia Mana", 2),
    })
    if not ok then return false, err end

    for _, key in ipairs(KEYS) do
        ok, err = runQuest(key[1], {
            hunt(key[2], key[3], key[4]),
        })
        if not ok then return false, err end
    end

    bankDrops()
    print(LABEL .. ": complete")
    return true
end

function M.main()
    local ok, err = run()
    if not ok then
        print(LABEL .. ": " .. tostring(err))
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
