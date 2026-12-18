--- name: Gold Farm
--- keywords: gold, farm, honor hall, honorhall, battlegrounde, money, million
--- input[Gold]: number, 1000000

-- Gold farm to a target amount: a port of CoreFarms.Gold's cascade
-- without the boosts. Members level 61+ farm Honor Hall first
-- (quests 3992/3993 in the Ice Demon cell, r1 Center), everyone
-- level 61+ falls back to Battle Ground E (quests 3991/3992, r2).
-- Below 61 neither bracket's quests open, so the farm stops and
-- says so; Skua's Berserker Bunny sell loop is not ported (Lua
-- selling travels to the shop every time). The loop stops at the
-- gold target only, whatever the level does on the way.
--
-- M.farm(goldTarget) is exported for scripts that need a gold
-- amount first (the Royal ShadowScythe Blade's 1,000,000).

local IS_MAIN = bot.isMain()

local M = {}

local Farm = require("lib.farm")

local DEFAULT_GOLD = 1000000
local MIN_LEVEL = 61
local GOLD_ONLY_LEVEL = 101

local HONOR_HALL = {
    label = "Gold Farm (Honor Hall)",
    quests = { 3992, 3993 },
    map = "honorhall",
    cell = "r1",
    pad = "Center",
    no_quest_error = "no Honor Hall quest is unlocked",
}

local BATTLE_GROUND_E = {
    label = "Gold Farm (Battle Ground E)",
    quests = { 3991, 3992 },
    map = "battlegrounde",
    cell = "r2",
    pad = "Center",
    no_quest_error = "no Battle Ground E quest is unlocked",
}

local function input(name, fallback)
    local inputs = (MINERVA and MINERVA.inputs) or {}
    local value = inputs[name]
    if value == nil or value == "" then return fallback end
    return value
end

function M.farm(goldTarget)
    goldTarget = goldTarget or DEFAULT_GOLD
    local gold = tonumber(engine.player.gold) or 0
    if gold >= goldTarget then
        print("Gold Farm: already holding " .. gold .. "/" .. goldTarget)
        return true
    end
    local level = tonumber(engine.player.level) or 0
    if level < MIN_LEVEL then
        print("Gold Farm: needs level " .. MIN_LEVEL
            .. " for the Honor Hall / Battle Ground E brackets"
            .. " (at level " .. level .. ", gold " .. gold
            .. "/" .. goldTarget .. ")")
        return false
    end
    if engine.player.upgraded then
        if Farm.run(HONOR_HALL, GOLD_ONLY_LEVEL, goldTarget) then
            return true
        end
        print("Gold Farm: Honor Hall stopped short, "
            .. "falling back to Battle Ground E")
    end
    return Farm.run(BATTLE_GROUND_E, GOLD_ONLY_LEVEL, goldTarget)
end

function M.main()
    local goldTarget = math.floor(tonumber(input("Gold", DEFAULT_GOLD)) or 0)
    if goldTarget < 1 then goldTarget = DEFAULT_GOLD end
    return M.farm(goldTarget)
end

if IS_MAIN then
    M.main()
end

return M
