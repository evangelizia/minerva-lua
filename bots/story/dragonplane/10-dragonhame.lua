--- name: Dragonhame
--- keywords: story, etherstorm wastes, dragonhame, dragon plane, hs'sakar, core of the problem, protect the eggs, dragonheart infirmary, dracolich, artix swordhavenundead, dragonplane in peril

-- Dragonhame, ported from EtherStormWastes.Dragonhame in
-- refs/skua-scripts: quests 3497-3522 (chain slot 160, values
-- 1-22), from Hs'Sakar in firestorm through the dragonhame
-- hospital and the lair samples to Dragonplane in Peril, a
-- turn-in only quest. Items, quantities and map nodes come
-- from the quest definitions. The five mage reports in 3505
-- click five different nodes, so it sends the whole node list
-- until every report lands, the way Skua's MapItemQuest does.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function collectStep(map, needs)
    return { run = function()
        return Shared.collectMapItems(map, needs, { timeout = 180000 })
    end }
end

local function collectSendsStep(map, sends, items)
    return { run = function()
        return Shared.collectSends(map, sends, items, { timeout = 180000 })
    end }
end

local QUESTS = {
    { id = 3497, steps = {
        collectStep("firestorm", {
            { send = 2646, item = "Find Hs'Sakar", qty = 1 },
        }),
    } },
    { id = 3498, steps = {
        { map = "firestorm", monster = "Sulfur Imp",
            item = "Golden Flame Sigil", qty = 1 },
    } },
    { id = 3499, steps = {
        { map = "shadowfall", monster = "Skeletal Knight",
            item = "Undead defeated", qty = 10 },
    } },
    { id = 3501, steps = {
        { map = "fotia", monster = "Femme Cult Worshiper",
            item = "Cultist Interrogated", qty = 7 },
    } },
    { id = 3502, steps = {
        { map = "dragonplane", monster = "Earth Elemental",
            item = "Core of Earth", qty = 3 },
        { map = "dragonplane", monster = "Fire Elemental",
            item = "Core of Fire", qty = 3 },
        { map = "dragonplane", monster = "Water Elemental",
            item = "Core of Water", qty = 3 },
        { map = "dragonplane", monster = "Wind Elemental",
            item = "Core of Wind", qty = 3 },
    } },
    { id = 3503, steps = {
        { map = "natatorium", monster = "Merdraconian",
            item = "Scroll of Salubris", qty = 1 },
    } },
    { id = 3504, steps = {
        { map = "wanders", cell = "r5", pad = "Left",
            monster = "Lotus Spider", item = "Lotus Petal", qty = 5 },
        { map = "wanders", cell = "r2", pad = "Down",
            monster = "Kalestri Worshiper", item = "Talisman of Renewal",
            qty = 5 },
    } },
    { id = 3505, steps = {
        collectSendsStep("dragonrune", { 2649, 2650, 2651, 2652, 2653 }, {
            { item = "Maedoc's Report", qty = 1 },
            { item = "Mueran's Report", qty = 1 },
            { item = "Warlic's Report", qty = 1 },
            { item = "Sora to Hoshi's Report", qty = 1 },
            { item = "Neveya's Report", qty = 1 },
        }),
    } },
    { id = 3506, steps = {
        collectStep("dragonhame", {
            { send = 2647, item = "Dragon Egg", qty = 8 },
            { send = 2648, item = "Dragon Eggs Placed", qty = 1 },
        }),
    } },
    { id = 3507, steps = {
        { map = "dragonhame", monster = "Infected Dragon",
            item = "Sick Dragon Slain", qty = 1 },
    } },
    { id = 3509, steps = {
        { map = "dragonhame", monster = "Infected Dragon",
            item = "Infected Blood", qty = 3 },
    } },
    { id = 3511, steps = {
        { map = "lair", monster = "Dark Draconian",
            item = "Superior Dragon Blood", qty = 3 },
        { map = "lair", monster = "Venom Draconian",
            item = "Draconian Venom", qty = 3 },
        { map = "lair", monster = "Water Draconian",
            item = "Draconian Tears", qty = 3 },
        { map = "lair", monster = "Wyvern",
            item = "Wyvern Scales", qty = 3 },
    } },
    { id = 3512, steps = {
        { map = "lair", monster = "Dark Draconian",
            item = "Dark Draconian Essence", qty = 10 },
    } },
    { id = 3513, steps = {
        { map = "lair", monster = "Red Dragon",
            item = "Red Dragon's Scroll", qty = 1 },
    } },
    { id = 3514, steps = {
        { map = "swordhavenundead", cell = "Enter", pad = "Spawn",
            item = "Undead Slain", qty = 13 },
    } },
    { id = 3515, steps = {
        { map = "temple", monster = "Dracolich",
            item = "Undead Dragon Bones", qty = 1 },
    } },
    { id = 3516, steps = {
        { map = "dragonplane", monster = "Wind Elemental",
            item = "Pure Air Essence", qty = 3 },
        { map = "dragonplane", monster = "Earth Elemental",
            item = "Pure Earth Essence", qty = 3 },
        { map = "dragonplane", monster = "Fire Elemental",
            item = "Pure Fire Essence", qty = 3 },
        { map = "dragonplane", monster = "Water Elemental",
            item = "Pure Water Essence", qty = 3 },
    } },
    { id = 3517, steps = {
        { map = "battleundera", monster = "Skeletal Fire Mage",
            item = "Undead Fire Marrow", qty = 6 },
        { map = "battleundera", monster = "Skeletal Ice Mage",
            item = "Undead Ice Marrow", qty = 6 },
    } },
    { id = 3518, steps = {
        { map = "battleundera", monster = "Lich",
            item = "Necromantic Rune", qty = 6 },
    } },
    { id = 3519, steps = {
        { map = "dragonheart", monster = "Zombie Dragon",
            item = "Dragon Subdued", qty = 10 },
    } },
    { id = 3520, steps = {
        { map = "infirmary", monster = "Proto-Earth Dracolich",
            item = "Proto-Earth Dracolich", qty = 1 },
    } },
    { id = 3522, steps = {} },
}

function M.main()
    if Shared.chainCompleted(bot.quest(3522)) then
        print("Dragonhame: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("Dragonhame: " .. tostring(err))
            print("Dragonhame: not complete")
            return false
        end
    end
    print("Dragonhame: complete")
    return true
end

M.dragonhame = M.main

if IS_MAIN then
    M.main()
end

return M
