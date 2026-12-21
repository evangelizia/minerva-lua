--- name: Shinrin Grove
--- keywords: story, yokai, shinrin grove, shinringrove, green shell, greenshell, kame, otoroshi, nagami, shinrin do

-- ShinrinGrove, the middle chapter of the Yokai story, ported from
-- Yokai.cs ShinrinGrove: quests 6462-6473 (chain slot 277, values
-- 11-21; 6473 is unslotted). The fighting moves between Shinrin
-- Grove and Green Shell the way Skua's steps do; 6469's Luminous
-- Spores come from Reishi in Shinrin Grove (Green Shell has no
-- Reishi on the wiki's location page). Skua equips its Solo class
-- for Otoroshi (6464) and Nagami (6472); those swaps are not
-- ported, as in the other saga ports, so fights use the equipped
-- class and a solo-capable one wants bringing. Items, quantities
-- and droppers cross-checked against the wiki's Ai No Miko's
-- Quests page (Shinrin Grove and For the Road), Kame's Quests
-- page (6463-6472) and the quest definitions.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Shared = require("lib.shared")

local QUESTS = {
    { id = 6462, steps = {
        { map = "shinringrove", monster = "Kame",
            item = "Kame Defeated", qty = 1 },
    } },
    { id = 6463, steps = {
        { map = "shinringrove", monster = "Reishi",
            item = "Reishi Caps", qty = 6 },
        { map = "shinringrove", monster = "Tsurubebi",
            item = "Tsurubebi Flame", qty = 3 },
    } },
    { id = 6464, steps = {
        { map = "shinringrove", collect = {
            { send = 5962, item = "Meal Offered", qty = 1 },
        } },
        { map = "shinringrove", cell = "r4a", pad = "Left",
            monster = "Otoroshi", item = "Otoroshi Defeated", qty = 1 },
    } },
    { id = 6465, steps = {
        { map = "greenshell", collect = {
            { send = 5964, item = "Water Bucket", qty = 5 },
        } },
        { map = "greenshell", monster = "Tsurubebi",
            item = "Tsurubebi Extinguished", qty = 5 },
    } },
    { id = 6466, steps = {
        { map = "greenshell", monster = "Tsukumogami",
            item = "Tsukumogami Expelled", qty = 6 },
    } },
    { id = 6467, steps = {
        { map = "shinringrove", monster = "Kodama",
            item = 'Kodama "Convinced"', qty = 6 },
    } },
    { id = 6468, steps = {
        { map = "shinringrove", monster = "Moglinberry Bush",
            item = "Moglinberry Bushels", qty = 8 },
    } },
    { id = 6469, steps = {
        { map = "greenshell", collect = {
            { send = 5965, item = "Rain Lily", qty = 8 },
        } },
        { map = "shinringrove", monster = "Reishi",
            item = "Luminous Spores", qty = 6 },
    } },
    { id = 6470, steps = {
        { map = "greenshell", collect = {
            { send = 5966, item = "Lake Explored", qty = 1 },
        } },
        { map = "greenshell", monster = "Merdraconian",
            item = "Merdraconians Slain", qty = 3 },
    } },
    { id = 6471, steps = {
        { map = "greenshell", collect = {
            { send = 5967, item = "Shinrin Do", qty = 1 },
        } },
    } },
    { id = 6472, steps = {
        { map = "greenshell", monster = "Nagami",
            item = "Nagami Defeated", qty = 1 },
    } },
    { id = 6473, steps = {
        { map = "shinringrove", monster = "Moglinberry Bush",
            item = "Moglinberry Bushels", qty = 8 },
        { map = "shinringrove", monster = "Reishi",
            item = "Reishi Caps", qty = 6 },
    } },
}

function M.main()
    -- 6473 is repeatable and unslotted, so it never reads completed; Skua
    -- gates on 6472 alone. Slot 278 completion supersedes this chapter
    -- too, since slot 277 clears once progress moves on to 278.
    if Shared.chainCompleted(bot.quest(6472))
        or Shared.chainCompleted(bot.quest(6494)) then
        print("ShinrinGrove: already complete")
        return true
    end
    for _, entry in ipairs(QUESTS) do
        local ok, err = Class.runQuest(entry.id, entry.steps, entry.opts)
        if not ok then
            print("ShinrinGrove: " .. tostring(err))
            print("ShinrinGrove: not complete")
            return false
        end
    end
    print("ShinrinGrove: complete")
    return true
end

if IS_MAIN then
    M.main()
end

return M
