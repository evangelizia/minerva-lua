--- name: Casparilla
--- keywords: casparilla, story, citadel ruins, nation, elite void sword pet

-- Casparilla, ported from CitadelRuins.CasparillasQuests in
-- refs/skua-scripts: quests 6669-6682 (chain slot 292, values
-- 1-13) ending at Staying Humble (6682), which rewards the Elite
-- Void Sword Pet. Items and quantities come from the quest
-- definitions. She Needs a Hero (6675) advances chain slot 3008
-- and hunts doomvault's MonMapID 21 for its princess item, the
-- way Skua's UpdateQuest(3008) + HuntMonsterMapID does; the slot
-- advance runs here as the first step, before the hunt. Staying
-- Humble farms Twisted Armor Pieces off ArchFiend DragonLord in
-- underlair (Skua's KillArchFiendDragonLord class swaps are not
-- ported: bring a solo-capable class). The Citadel Ruins DoAll
-- wrapper (level 30, Good rank 10, Murry and Polish chains) is
-- not part of this segment; bots/story/nation/citadel-ruins
-- covers the Murry + Polish Citadel Ruins parts.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function huntDoomvaultPrincess()
    Shared.updateChain(3008)
    local arrived = bot.travel("doomvault")
    if arrived == false then
        return false, "could not join doomvault"
    end
    local cell
    for monMapId, row in pairs(engine.placements()) do
        if monMapId == 21 and row.cell then cell = row.cell break end
    end
    if not cell then
        return false, "no MonMapID 21 placement in doomvault"
    end
    return Shared.huntInCell("doomvault", cell, nil, 21,
        "Your Princess is Not in this Castle", 1, { timeout = false })
end

local QUESTS = {
    { id = 6669, steps = {
        { map = "forest", monster = "Boss Zardman",
            item = "One Spiky Boy", qty = 1 },
    } },
    { id = 6671, steps = {
        { map = "bludrut2", monster = "Shadow Creeper",
            item = "New Disguise", qty = 1 },
    } },
    { id = 6672, steps = {
        { map = "marsh2", monster = "Thrax Ironhide",
            item = "Large Piece of Armor", qty = 1 },
    } },
    { id = 6673, steps = {
        { map = "sleuthhound", monster = "Harmoire",
            item = "A Fancy, Shmancy New Outfit", qty = 1 },
    } },
    { id = 6674, steps = {
        { map = "noobshire", monster = "Kittarian Mouse Eater",
            item = "Small Bowl-shaped Eating Tool", qty = 1 },
    } },
    { id = 6675, steps = {
        { run = huntDoomvaultPrincess },
    } },
    { id = 6676, steps = {
        { map = "beachparty", monster = "Sun Flare",
            item = "Ready for the Beach", qty = 3 },
    } },
    { id = 6677, steps = {
        { map = "marsh", monster = "Dreadspider",
            item = "Crawly Leg", qty = 1 },
    } },
    { id = 6678, steps = {
        { map = "iceplane", monster = "Enfield",
            item = "Big Fluffy Doggo", qty = 1 },
    } },
    { id = 6679, steps = {
        { map = "lair", monster = "Red Dragon",
            item = "Limited Time Drop", qty = 1 },
    } },
    { id = 6680, steps = {
        { map = "ledgermayne", monster = "Ledgermayne",
            item = "Concentrated Mana Extracted", qty = 2 },
    } },
    { id = 6681, steps = {
        { map = "palace", monster = "Invisible",
            item = "...Something? Slain", qty = 5 },
    } },
    { id = 6682, steps = {
        { map = "underlair", monster = "ArchFiend DragonLord",
            item = "Twisted Armor Piece", qty = 3 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(6682)) then
        print("Casparilla: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("Casparilla: " .. tostring(err))
            print("Casparilla: not complete")
            return false
        end
    end
    print("Casparilla: complete")
    return true
end

M.casparilla = M.main

if IS_MAIN then
    M.main()
end

return M
