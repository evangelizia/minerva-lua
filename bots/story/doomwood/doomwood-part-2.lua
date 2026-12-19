--- name: Doomwood Part 2
--- keywords: doomwood part 2, doomwood, necropolis dungeon, necrodungeon, necropolis cavern, necrocavern, story

-- Doomwood Part 2, ported from CoreDoomwood's NecropolisDungeon
-- and NecropolisCavern sections: quests 2044-2077 descending the
-- necropolis and bringing it down. The descent kills are
-- any-monster hunts in the Down cells, and the five dracolich
-- heads (2060) are hunted by MonMapID placement the way Skua
-- hunts them. Skua's class swaps are not ported, as in the other
-- saga ports: fights use the equipped class.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function huntMapIdStep(map, mapId, item)
    return { run = function()
        bot.travel(map)
        local cell
        for id, row in pairs(engine.placements()) do
            if tonumber(id) == mapId then
                cell = row.cell
                break
            end
        end
        if not cell then
            return false, "no placement for monster " .. mapId
        end
        return Shared.huntInCell(map, cell, "Left", mapId, item, 1,
            { timeout = false })
    end }
end

local QUESTS = {
    -- Necropolis Dungeon
    { id = 2044, steps = {
        { map = "necrodungeon", cell = "r6", pad = "Down",
          item = "1 Floor Descended", qty = 10 },
    } },
    { id = 2045, steps = {
        { map = "necrodungeon", collect = {
            { send = 1001, item = "History Page 1", qty = 1 },
        } },
        { map = "necrodungeon", monster = "Necropolis Soldier",
          item = "Necropolis Soldier Slain", qty = 7 },
    } },
    { id = 2046, steps = {
        { map = "necrodungeon", collect = {
            { send = 1015, item = "Gilded Slimeskull", qty = 5 },
        } },
        { map = "necrodungeon", collect = {
            { send = 1002, item = "History Page 2", qty = 1 },
        } },
    } },
    { id = 2047, steps = {
        { map = "necrodungeon", collect = {
            { send = 1003, item = "History Page 3", qty = 1 },
        } },
        { map = "necrodungeon", monster = "Slimeskull",
          item = "Slime Sentry Squished", qty = 8 },
    } },
    { id = 2048, steps = {
        { map = "necrodungeon", collect = {
            { send = 1004, item = "History Page 4", qty = 1 },
        } },
        { map = "necrodungeon", monster = "Necropolis Soldier",
          item = "Slimed Elevator Key", qty = 1 },
        { map = "necrodungeon", monster = "Ghoul",
          item = "Ghoul Guardian Slain", qty = 4 },
    } },
    { id = 2049, steps = {
        { map = "necrodungeon", cell = "r11", pad = "Down",
          item = "1 Floor Descended", qty = 10 },
    } },
    { id = 2050, steps = {
        { map = "necrodungeon", collect = {
            { send = 1005, item = "History Page 5", qty = 1 },
        } },
        { map = "necrodungeon", collect = {
            { send = 1016, item = "Beacon of Hope Placed", qty = 3 },
        } },
        { map = "necrodungeon", monster = "Slimeskull",
          item = "Suspicious Slime Bribed", qty = 3 },
        { map = "necrodungeon", monster = "Necropolis Soldier",
          item = "Suspicious Soldier Bribed", qty = 4 },
    } },
    { id = 2051, steps = {
        { map = "necrodungeon", collect = {
            { send = 1017, item = "Bonedust", qty = 5 },
        } },
        { map = "necrodungeon", collect = {
            { send = 1006, item = "History Page 6", qty = 1 },
        } },
    } },
    { id = 2052, steps = {
        { map = "necrodungeon", collect = {
            { send = 1007, item = "History Page 7", qty = 1 },
        } },
        { map = "necrodungeon", monster = "Slimeskull",
          item = "Vial of Slime Scent", qty = 9 },
    } },
    { id = 2053, steps = {
        { map = "necrodungeon", collect = {
            { send = 1008, item = "History Page 8", qty = 1 },
        } },
        { map = "necrodungeon", monster = "Doom Crawler",
          item = "Doomcrawler Destroyed", qty = 1 },
    } },
    { id = 2054, steps = {
        { map = "necrodungeon", collect = {
            { send = 1009, item = "History Page 9", qty = 1 },
        } },
        { map = "necrodungeon", collect = {
            { send = 1018, item = "Crawler Fed", qty = 8 },
        } },
        { map = "necrodungeon", monster = "Ghoul",
          item = "Chunk of Crawler Food", qty = 8 },
    } },
    { id = 2055, steps = {
        { map = "necrodungeon", collect = {
            { send = 1010, item = "History Page 10", qty = 1 },
        } },
        { map = "necrodungeon", monster = "Necropolis Soldier",
          item = "Bony Elevator Key", qty = 1 },
    } },
    { id = 2056, steps = {
        { map = "necrodungeon", cell = "r18", pad = "Down",
          item = "1 Floor Descended", qty = 10 },
    } },
    { id = 2057, steps = {
        { map = "necrodungeon", collect = {
            { send = 1016, item = "Beacon of Hope Placed", qty = 5 },
        } },
        { map = "necrodungeon", collect = {
            { send = 1011, item = "History Page 11", qty = 1 },
        } },
    } },
    { id = 2058, steps = {
        { map = "necrodungeon", collect = {
            { send = 1012, item = "History Page 12", qty = 1 },
        } },
        { map = "necrodungeon", monster = "Necropolis Soldier",
          item = "Soldier Swayed", qty = 7 },
    } },
    { id = 2059, steps = {
        { map = "necrodungeon", collect = {
            { send = 1019, item = "Slimed Dracolich Teeth", qty = 5 },
        } },
        { map = "necrodungeon", collect = {
            { send = 1013, item = "History Page 13", qty = 1 },
        } },
    } },
    { id = 2060, steps = {
        huntMapIdStep("necrodungeon", 49, "Dracolich Head 1 Defeated!"),
        huntMapIdStep("necrodungeon", 50, "Dracolich Head 2 Defeated!"),
        huntMapIdStep("necrodungeon", 46, "Dracolich Head 3 Defeated!"),
        huntMapIdStep("necrodungeon", 47, "Dracolich Head 4 Defeated!"),
        huntMapIdStep("necrodungeon", 48, "Dracolich Head 5 Defeated!"),
    } },
    { id = 2061, steps = {
        { map = "necrodungeon", collect = {
            { send = 1020, item = "Who could THIS be?!", qty = 1 },
        } },
    } },
    -- Necropolis Cavern
    { id = 2070, steps = {
        { map = "necrocavern", monster = "Shadowstone Elemental",
          item = "Shadowstone Shattered", qty = 3 },
    } },
    { id = 2071, steps = {
        { map = "necrocavern", collect = {
            { send = 1042, item = "Beacon Shining", qty = 6 },
        } },
        { map = "necrocavern", monster = "Shadow Imp",
          item = "Shadow Imp Slain", qty = 6 },
    } },
    { id = 2072, steps = {
        { map = "necrocavern", collect = {
            { send = 1044, item = "Quill Found", qty = 1 },
        } },
        { map = "necrocavern", collect = {
            { send = 1045, item = "Parchment Retrieved", qty = 3 },
        } },
        { map = "necrocavern", monster = "Shadow Imp",
          item = "Shadow Ink Obtained", qty = 5 },
        { map = "necrocavern", monster = "Shadowstone Elemental",
          item = "Inkstone Obtained", qty = 1 },
    } },
    { id = 2073, steps = {
        { map = "necrocavern", monster = "Shadowstone Elemental",
          item = "Obsidian Key", qty = 1 },
    } },
    { id = 2074, steps = {
        { map = "necrocavern", monster = "Shadowstone Elemental",
          item = "Rock Intruder Shattered", qty = 3 },
        { map = "necrocavern", monster = "Shadow Imp",
          item = "Imp Invader Slain", qty = 4 },
    } },
    { id = 2075, steps = {
        { map = "necrocavern", collect = {
            { send = 1043, item = "Light Elixir Poured", qty = 5 },
        } },
    } },
    { id = 2076, steps = {
        { map = "necrocavern", monster = "Shadow Dragon",
          item = "Shadow Dragon Defeated", qty = 1 },
    } },
    { id = 2077, steps = {
        { map = "necrocavern", monster = "Shadowstone Support",
          item = "Necropolis Floored", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(2077)) then
        print("DoomwoodPart2: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("DoomwoodPart2: " .. tostring(err))
            print("DoomwoodPart2: not complete")
            return false
        end
    end
    print("DoomwoodPart2: complete")
    return true
end

M.doomwoodPart2 = M.main

if IS_MAIN then
    M.main()
end

return M
