--- name: Xan's Lair Story
--- keywords: story, xan, xan saga, xans saga, xan's lair, lair, volcano, xantown, xancave, shurpu, andesi, scoria, warlic

-- Xan's Lair story, ported from Story/XansLair.cs (DoAll): the volcano
-- levels (1242-1261, slot 53 values 1-20), the Andesi and Scoria quests
-- in xantown (1733-1740), then Warlic's library quests in the Ruins of
-- Shurpu (2151-2157). Extracted from ArchPaladin, which inlined the same
-- chain for its 5469 step and still runs it through this module.
--
-- Pyromancer does not need the saga: its token hunt in xancave r9 and
-- the Warlic shop buy work without it, as in Skua's
-- CoreDailies.Pyromancer. Fights use the equipped class, as in the
-- other ports.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local Class = require("lib.class")

local chainCompleted = Shared.chainCompleted

local function leaveXanTown()
    if engine.player.map
        and tostring(engine.player.map):lower() == "xantown" then
        bot.move("r12", "Left")
    end
    return true
end

local function runQuestList(list)
    for _, entry in ipairs(list) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("XansLair: " .. tostring(err))
            return false
        end
    end
    return true
end

-- XansLair.DoAll: the volcano levels (1242-1261, slot 53 values 1-20), the
-- Andesi and Scoria quests (1733-1740), then Warlic's library quests
-- (2151-2157). Collect sends are the map item ids Skua collects.
local XAN_VOLCANO = {
    { id = 1242, steps = {
        { map = "volcano", monster = "Lava Golem", item = "Charred Clue", qty = 7 },
    } },
    { id = 1243, steps = {
        { map = "volcano", collect = { { send = 526, item = "Eternal Ember", qty = 3 } } },
        { map = "volcano", monster = "Fire Imp", item = "Broiled Clue", qty = 7 },
    } },
    { id = 1244, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Cauterized Clue", qty = 1 },
    } },
    { id = 1245, steps = {
        { map = "volcano", collect = { { send = 527, item = "Blazing Campfire", qty = 8 } } },
        { map = "volcano", monster = "Lava Golem", item = "Blazing Clue", qty = 10 },
    } },
    { id = 1246, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Combustible Clue", qty = 1 },
    } },
    { id = 1247, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Flaming Clue", qty = 10 },
    } },
    { id = 1248, steps = {
        { map = "volcano", collect = { { send = 528, item = "Wisps of Smoke", qty = 12 } } },
    } },
    { id = 1249, steps = {
        { map = "volcano", monster = "Flamethrower Dwakel", item = "Toasted Clue", qty = 1 },
    } },
    { id = 1250, steps = {
        { map = "volcano", collect = { { send = 529, item = "Lava Shard", qty = 8 } } },
        { map = "volcano", monster = "Fire Imp", item = "Torched Clue", qty = 10 },
    } },
    { id = 1251, steps = {
        { map = "volcano", monster = "Flamethrower Dwakel", item = "Incincerated Clue", qty = 1 },
    } },
    { id = 1252, steps = {
        { map = "volcano", collect = { { send = 530, item = "Basalt Rock", qty = 10 } } },
        { map = "volcano", monster = "Fire Imp", item = "Melted Clue", qty = 10 },
    } },
    { id = 1253, steps = {
        { map = "volcano", monster = "Flame Elemental", item = "Ash-Covered Clue", qty = 1 },
    } },
    { id = 1254, steps = {
        { map = "volcano", collect = { { send = 531, item = "Kindling Log", qty = 12 } } },
    } },
    { id = 1255, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Roasted Clue", qty = 15 },
    } },
    { id = 1256, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Scorched Clue", qty = 1 },
    } },
    { id = 1257, steps = {
        { map = "volcano", collect = { { send = 532, item = "Flaming Torches", qty = 10 } } },
    } },
    { id = 1258, steps = {
        { map = "volcano", monster = "Flamethrower Dwakel", item = "Seared Clue", qty = 1 },
    } },
    { id = 1259, steps = {
        { map = "volcano", monster = "Fire Imp", item = "Singed Clue", qty = 15 },
    } },
    { id = 1260, steps = {
        { map = "volcano", collect = { { send = 533, item = "Living Eternal Ember", qty = 6 } } },
        { map = "volcano", monster = "Fire Imp", item = "Smoking Clue", qty = 13 },
    } },
    { id = 1261, steps = {
        { map = "volcano", monster = "Magman", item = "Magman Defeated", qty = 1 },
    } },
}

local XAN_TOWN = {
    { id = 1733, steps = {
        { map = "xantown", collect = { { send = 922, item = "The Mill is Sealed", qty = 1 } } },
    } },
    { id = 1734, steps = {
        { map = "xantown", monster = "Fire Imp", item = "The Mill Key", qty = 1 },
    } },
    { id = 1735, steps = {
        { map = "xantown", monster = "Fire Imp", item = "Fire Monster Cleared", qty = 12 },
    } },
    { id = 1736, steps = {
        { map = "xantown", monster = "Fire Imp", item = "The Only Bucket In Town", qty = 1 },
    } },
    { id = 1737, steps = {
        { map = "xantown", collect = { { send = 923, item = "Blazing Inferno Doused", qty = 4 } } },
    } },
    { id = 1738, steps = {
        { map = "xantown", collect = { { send = 924, item = "Andesi's Pendant", qty = 1 } } },
    } },
    { id = 1739, steps = {
        { map = "xantown", collect = { { send = 925, item = "Deliver Pendant to Scoria", qty = 1 } } },
    } },
    { id = 1740, steps = {
        { run = leaveXanTown },
        { map = "xantown", monster = "Xan", item = "Got Some Xanswers", qty = 1 },
        { run = leaveXanTown },
    } },
}

local XAN_WARLIC = {
    { id = 2151, steps = {
        { map = "xancave", collect = { { send = 1220, item = "Library Door Located!", qty = 1 } } },
    } },
    { id = 2152, steps = {
        { map = "xancave", monster = "Lava Goblin", item = "Shurpu Fire Gem", qty = 10 },
    } },
    { id = 2153, steps = {
        { map = "xancave", collect = { { send = 1221, item = "Library Door Unlocked", qty = 1 } } },
    } },
    { id = 2154, steps = {
        { map = "xancave", monster = "Lava Goblin", item = "Monster Cleared", qty = 15 },
    } },
    { id = 2155, steps = {
        { map = "xancave", collect = { { send = 1223, item = "Board", qty = 8 } } },
        { map = "xancave", monster = "Lava Goblin", item = "Fire Salts", qty = 10 },
        { map = "xancave", monster = "Lava Goblin", item = "Fire Wire", qty = 10 },
    } },
    { id = 2156, steps = {
        { map = "xancave", monster = "Shurpu Ring Guardian", item = "Ring of Shurpu", qty = 1 },
    } },
    { id = 2157, steps = {
        { map = "xancave", collect = { { send = 1222, item = "Here's Xan", qty = 1 } } },
    } },
}

local function xanLair()
    if chainCompleted(bot.quest(2157)) then return true end
    print("XansLair: running Xan's Lair quests")
    if not chainCompleted(bot.quest(1261)) then
        if not runQuestList(XAN_VOLCANO) then return false end
    end
    if not chainCompleted(bot.quest(1740)) then
        if not runQuestList(XAN_TOWN) then return false end
        leaveXanTown()
    end
    if not runQuestList(XAN_WARLIC) then return false end
    print("XansLair: Xan's Lair complete")
    return true
end

function M.main()
    return xanLair()
end

M.xanLair = M.main
M.leaveXanTown = leaveXanTown

if IS_MAIN then
    M.main()
end

return M
