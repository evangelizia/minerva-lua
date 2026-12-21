--- name: Shadowfortress
--- keywords: story, yokai, shadowfortress, shadow fortress, heiwa valley, heiwavalley, jaaku, shogun of shadows, 8th head of orochi, onryo, wasabi

-- Shadowfortress, the closing chapter of the Yokai story, ported
-- from Yokai.cs Shadowfortress: quests 6474-6483 in Heiwa Valley
-- (chain slot 277, values 22-31), then 6485-6494 in Shadow
-- Fortress (chain slot 278, values 1-10), ending at Defeat
-- Jaaku!, who drops the Shogun of Shadows armor. Skua jumps from
-- 6483 to 6485: 6484 is the repeatable Void Shogun farming quest
-- in Heiwa Valley, not part of the chain, so it is not run here.
-- Skua equips its Solo class for Onryo (6483), the Orochi heads
-- (6493) and Jaaku (6494) and hunts Onryo and Jaaku by MapID;
-- those swaps are not ported, as in the other saga ports, so
-- hunts go by monster name, fights use the equipped class, and a
-- solo-capable class wants bringing for Jaaku. 6481's Spirit Eyes
-- drop from several Heiwa Valley monsters on the wiki, but Skua
-- farms them off Inugami, so that step stays pinned to Inugami.
-- 6493's last requirement is counted by item id (44793), whose
-- name the wiki spells with the quest's trailing "!" while the
-- quest definition spells it without. Items, quantities,
-- droppers and shop rows cross-checked against the wiki's Ai No
-- Miko's Quests page (Heiwa Valley and Shadow Fortress
-- sections), Koro's Quests and 8th Head of Orochi's Quests
-- pages, the Wasabi item page (Kyo's shop, Heiwa Valley) and the
-- quest definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local function collectSendsStep(map, sends, items)
    return { run = function()
        return Shared.collectSends(map, sends, items, { timeout = 180000 })
    end }
end

local function buyWasabi()
    if bot.inventory.count("Wasabi") >= 1 then return true end
    return Shared.buyAndWait(1608, "heiwavalley", "Wasabi", 1)
end

local QUESTS = {
    { id = 6474, steps = {
        { map = "heiwavalley", monster = "Abumi Guchi",
            item = "Abumi Guchi Slain", qty = 10 },
    } },
    { id = 6475, steps = {
        { map = "heiwavalley", monster = "Shadow Samurai",
            item = "Pilfered Armor", qty = 5 },
        { map = "heiwavalley", monster = "Shadow Samurai",
            item = "Stolen Sword", qty = 5 },
    } },
    { id = 6476, steps = {
        { map = "heiwavalley", collect = {
            { send = 5968, item = "Bones Burnt", qty = 6 },
        } },
        { map = "heiwavalley", monster = "Kosenjobi",
            item = "Kosenjobi Flame", qty = 6 },
    } },
    { id = 6477, steps = {
        { map = "heiwavalley", monster = "Goryo",
            item = "Goryo Banished", qty = 10 },
    } },
    { id = 6478, steps = {
        { map = "heiwavalley", monster = "Kosenjobi",
            item = "Spectral Heat", qty = 5 },
        { run = buyWasabi },
    } },
    { id = 6479, steps = {
        { map = "heiwavalley", monster = "Abumi Guchi",
            item = "Guchi Fur", qty = 6 },
    } },
    { id = 6480, steps = {
        { map = "heiwavalley", monster = "Inugami",
            item = "Howl of the Inugami", qty = 1 },
    } },
    { id = 6481, steps = {
        { map = "heiwavalley", monster = "Inugami",
            item = "Spirit Eyes", qty = 4 },
        { map = "heiwavalley", collect = {
            { send = 5970, item = "Ghost Flowers", qty = 8 },
        } },
    } },
    { id = 6482, steps = {
        { map = "heiwavalley", collect = {
            { send = 5971, item = "Incense Lit", qty = 1 },
        } },
        { map = "heiwavalley", collect = {
            { send = 5972, item = "Follow the Trail", qty = 8 },
        } },
    } },
    { id = 6483, steps = {
        { map = "heiwavalley", monster = "Onryo",
            item = "Onryo Slain", qty = 1 },
    } },
    { id = 6485, steps = {
        { map = "shadowfortress", cell = "r2", pad = "Left",
            monster = "Restless Spirit",
            item = "Restless Spirit Calmed", qty = 8 },
    } },
    { id = 6486, steps = {
        { map = "shadowfortress", monster = "Shadow Samurai",
            item = "Samurai Disarmed", qty = 8 },
    } },
    { id = 6487, steps = {
        { map = "shadowfortress", collect = {
            { send = 5973, item = "Scout the Fortress", qty = 1 },
        } },
    } },
    { id = 6488, steps = {
        { map = "shadowfortress", collect = {
            { send = 5974, item = "Shadow Banished", qty = 1 },
        } },
        { map = "shadowfortress", monster = "Living Shadow",
            item = "Shadow Essence", qty = 7 },
    } },
    { id = 6489, steps = {
        { map = "shadowfortress", monster = "Shadow Samurai",
            item = "Samurai Recruited", qty = 8 },
    } },
    { id = 6490, steps = {
        { map = "shadowfortress", collect = {
            { send = 5975, item = "Heads Fed", qty = 7 },
        } },
        { map = "shadowfortress", monster = "Creeping Shadow",
            item = "Shadows Slain", qty = 7 },
    } },
    { id = 6491, steps = {
        { map = "shadowfortress", monster = "7th Head of Orochi",
            item = "7th Head Defeated", qty = 1 },
    } },
    { id = 6492, steps = {
        collectSendsStep("shadowfortress", { 5976, 5979 }, {
            { item = "Break Through the Wall", qty = 1 },
            { item = "Get to the Roof", qty = 1 },
        }),
    } },
    { id = 6493, steps = {
        { map = "shadowfortress", monster = "6th Head of Orochi",
            item = "6th Head Defeated", qty = 1 },
        { map = "shadowfortress", monster = "5th Head of Orochi",
            item = "5th Head Defeated", qty = 1 },
        { map = "shadowfortress", monster = "4th Head of Orochi",
            item = "4th Head Defeated", qty = 1 },
        { map = "shadowfortress", monster = "3rd Head of Orochi",
            item = "3rd Head Defeated", qty = 1 },
        { map = "shadowfortress", monster = "2nd Head of Orochi",
            item = "2nd Head Defeated", qty = 1 },
        { map = "shadowfortress", monster = "1st Head of Orochi",
            item = "1st Head Defeated", qty = 1 },
        { map = "shadowfortress", collect = {
            { send = 5977, item = 44793, qty = 1 },
        } },
    } },
    { id = 6494, steps = {
        { map = "shadowfortress", monster = "Jaaku",
            item = "Jaaku Defeated", qty = 1 },
    } },
}

function M.main()
    if Shared.chainCompleted(bot.quest(6494)) then
        print("Shadowfortress: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        -- The shadowfortress map SWF fetch fails intermittently
        -- (pad resolution dies with "map not loaded"), which
        -- looks exactly like a join failure here. One fresh
        -- travel attempt usually loads it fine.
        local attempts = 0
        while not ok and attempts < 2 do
            attempts = attempts + 1
            print("Shadowfortress: quest " .. entry.id .. " retry "
                .. attempts .. ": " .. tostring(err))
            bot.wait(3000)
            ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        end
        if not ok then
            print("Shadowfortress: " .. tostring(err))
            print("Shadowfortress: not complete")
            return false
        end
    end
    print("Shadowfortress: complete")
    return true
end

if IS_MAIN then
    M.main()
end

return M
