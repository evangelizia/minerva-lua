--- name: Eclipse Ascension Badge
--- keywords: eclipse ascension, badge, hallowed remains, rite of ascension, ascendeclipse, victor matsuri, masakado, sliver of sunlight, sliver of moonlight, entwined eclipse

-- Eclipse Ascension Badge (quest 2739, level 95): turn in one
-- Hallowed Remains, which the Ascension of the Eclipse dungeon
-- grants on completion. Ported from the Entwined Eclipse
-- Ultras scripts in refs/skua-scripts (0GreatbladeOfTheEntwinedEclipse
-- phases 1-4, Masakado, MidnightSun, SolsticeMoon and
-- AscensionoftheEclipse), trimmed to the badge: Victor Matsuri
-- (10290-10294) and Masakado (10295) for Victor of the Festival,
-- one Shrine/Temple run each for a Sliver of Sunlight/Moonlight
-- (dailies 9304/9303 turn in during the run), the Rite of
-- Ascension merge (shop 2303 in templeshrine), one Ascension
-- dungeon run for the Remains, then 2739. Skua's army sync,
-- alternating-taunter assignment, Oracle class-state reset and
-- Scroll of Enrage crafting are not ported; the dungeon
-- mechanics live in rules/eclipse-ascension (Counter Attack
-- hold, elected-tank taunt with an owned scroll), fights use
-- the equipped class (King's Echo is equipped for Masakado
-- when owned, per the Skua solo flow, else the current class
-- stays), and rooms are cleared in Skua's order with both
-- Ascension bosses fought one at a time rather than split.
-- Rerunning skips finished steps by quest chain and held
-- items, so a profile that already has the Rite or slivers
-- only runs what is left.

local IS_MAIN = bot.isMain()

local M = {}

local Class = require("lib.class")
local Leveling = require("bots.farm.leveling")
local Shared = require("lib.shared")

local LABEL = "EclipseAscension"
local RULES = "rules.eclipse-ascension"
local BADGE_QUEST = 2739
local RITE_SHOP = 2303
local MAX_RUNS = 10
local KILL_TIMEOUT = 600000

local VICTOR_STORY = {
    { id = 10290, monster = "Kitsune Himawari", item = "Sunny Fox Tail" },
    { id = 10291, monster = "NeOni", item = "NeOni Prop Horn" },
    { id = 10292, monster = "Narcis Arrhythmia", item = "Bloodsoaked Omamori" },
    { id = 10293, monster = "Haruki Matsuoka", item = "Broken Oni Horn" },
    { id = 10294, monster = "Lady Laidronette", item = "Sunrise Amulet" },
}

local MASAKADO_CLASSES = {
    "King's Echo", "Legion Revenant", "ArchPaladin", "Lord of Order",
    "LightCaster", "StoneCrusher",
}

local DROPS = {
    "Agehachou Crest", "Victor of the Festival",
    "Sliver of Sunlight", "Sliver of Moonlight",
    "Solstice Sundew", "Midnight Moondrop", "Hallowed Remains",
}

local PUBLISHED = {
    "Masakado",
    "Dying Light", "Shining Star", "Dawn Knight", "Hollow Solstice",
    "Lunar Haze", "Faithless Deer", "Shackled Fairy", "Hollow Midnight",
    "Fallen Star", "Blessless Deer", "Suffocated Light",
    "Imprisoned Fairy", "Moon Haze", "Sunset Knight",
    "Ascended Solstice", "Ascended Midnight",
}

local function finish(ok)
    if ok then
        for _, name in ipairs(PUBLISHED) do
            bot.combat.rules(name, nil)
        end
        print(LABEL .. ": complete")
    else
        print(LABEL .. ": not complete")
    end
    return ok
end

local function fail(err)
    print(LABEL .. ": " .. tostring(err))
    return finish(false)
end

local function runQuest(id, steps, opts)
    local ok, err = Class.runQuest(id, steps, opts)
    if not ok then return false, "quest " .. id .. " " .. tostring(err) end
    return true
end

-- Holds at least qty of an item in the bag, pulling a banked copy
-- in when the bag is short.
local function ensureBagged(item, qty)
    qty = qty or 1
    if bot.inventory.count(item) >= qty then return true end
    if bot.inventory.owns(item) and bot.inventory.count(item, "bank") > 0 then
        local ok, err = Shared.withdrawBank(item)
        if not ok then return false, err end
    end
    return bot.inventory.count(item) >= qty
end

local function equipMasakadoClass()
    for _, name in ipairs(MASAKADO_CLASSES) do
        if bot.inventory.count(name) > 0
            or bot.inventory.count(name, "bank") > 0 then
            local ok, err = Class.equipClass(name)
            if ok then return name end
            print(LABEL .. ": could not equip " .. name .. ": "
                .. tostring(err))
            return nil
        end
    end
    print(LABEL .. ": no Masakado class owned, fighting with "
        .. tostring(engine.player.class))
    return nil
end

local function victorOfTheFestival()
    if bot.inventory.owns("Victor of the Festival") then
        return ensureBagged("Victor of the Festival", 1)
    end
    for _, entry in ipairs(VICTOR_STORY) do
        local ok, err = runQuest(entry.id, {
            { map = "victormatsuri", monster = entry.monster,
                item = entry.item, qty = 1 },
        })
        if not ok then return false, err end
    end
    equipMasakadoClass()
    bot.combat.rules("Masakado", RULES)
    local ok, err = runQuest(10295, {
        { map = "victormatsuri", monster = "Masakado",
            item = "Agehachou Crest", qty = 1 },
    }, {
        skipCompleted = false,
        choice = "Victor of the Festival",
        register_rewards = true,
    })
    if not ok then return false, err end
    return ensureBagged("Victor of the Festival", 1),
        "Victor of the Festival did not arrive after quest 10295"
end

local function resetInstance()
    bot.travel("whitemap", "Enter", "Spawn")
    bot.wait(1000)
end

local function waitSpawn(name, cell)
    pcall(engine.waitUntil, function()
        return bot.monster(name, cell) ~= nil
    end, 8000)
end

local function killCell(map, cell, pad, monsters)
    local arrived, joinErr = bot.travel(map, cell, pad)
    if arrived == false then
        return false, "could not enter " .. cell .. " in " .. map
            .. ": " .. tostring(joinErr)
    end
    bot.checkpoint()
    local function killNamed(name)
        bot.combat.rules(name, RULES)
        waitSpawn(name, cell)
        local guard = 0
        while bot.monster(name, cell) do
            guard = guard + 1
            if guard > 25 then
                return false, name .. " did not die in " .. cell
            end
            local result = bot.kill(name, { timeout = KILL_TIMEOUT })
            if result ~= "killed" and bot.monster(name, cell) then
                return false, name .. " fight ended: " .. tostring(result)
            end
        end
        return true
    end
    -- Named monsters first, in Skua's room order, then a sweep
    -- of anything left standing in the cell (the Solstice Enter
    -- room is a plain all-kill in Skua).
    for _, name in ipairs(monsters) do
        local ok, err = killNamed(name)
        if not ok then return false, err end
    end
    local guard = 0
    while true do
        local any = bot.monster(function() return true end, cell)
        if not any then break end
        guard = guard + 1
        if guard > 25 then
            return false, "monsters left standing in " .. cell
        end
        local ok, err = killNamed(any.name)
        if not ok then return false, err end
    end
    return true
end

local function runDungeon(map, rooms)
    resetInstance()
    for _, room in ipairs(rooms) do
        local ok, err = killCell(map, room[1], room[2], room[3])
        if not ok then return false, err end
    end
    return true
end

local function turnInDaily(id, reqItem)
    local q = bot.quest(id)
    local known, why = q.ensureKnown()
    if not known then
        print(LABEL .. ": daily " .. id .. " did not load: " .. tostring(why))
        return
    end
    if q.isDailyComplete() then return end
    if not q.isAccepted() then
        local accepted, err = Shared.acceptQuest(id)
        if not accepted then
            print(LABEL .. ": daily " .. id .. " did not accept: "
                .. tostring(err))
            return
        end
        q = accepted
    end
    if bot.inventory.count(reqItem) < 1 then return end
    local ok, err = Shared.turnIn(q, { register_rewards = true })
    if not ok then
        print(LABEL .. ": daily " .. id .. " turn-in failed: "
            .. tostring(err))
    end
end

-- Accepting the daily before the run so its turn-in piece
-- drops during the run; a completed daily or a refused accept
-- just leaves the run to the direct boss drops.
local function seedDaily(id)
    local q = bot.quest(id)
    local known = q.ensureKnown()
    if not known or q.isDailyComplete() or q.isAccepted() then return end
    Shared.acceptQuest(id)
end

local function farmSliver(item, dailyId, reqItem, map, rooms)
    local runs = 0
    while not ensureBagged(item, 1) do
        runs = runs + 1
        if runs > MAX_RUNS then
            return false, item .. " did not arrive after " .. MAX_RUNS
                .. " runs in " .. map
        end
        print(LABEL .. ": running " .. map .. " for " .. item
            .. " (run " .. runs .. ")")
        seedDaily(dailyId)
        local ok, err = runDungeon(map, rooms)
        if not ok then return false, err end
        turnInDaily(dailyId, reqItem)
    end
    return true
end

local function mergeRite()
    if bot.inventory.owns("Rite of Ascension") then
        return ensureBagged("Rite of Ascension", 1)
    end
    for _, item in ipairs({
        "Victor of the Festival", "Sliver of Sunlight", "Sliver of Moonlight",
    }) do
        if not ensureBagged(item, 1) then
            return false, item .. " missing for the Rite of Ascension merge"
        end
    end
    local bought, err = bot.shop(RITE_SHOP, "templeshrine")
        :buy("Rite of Ascension", 1)
    if not bought then
        return false, "Rite of Ascension merge failed: " .. tostring(err)
    end
    if not Shared.waitFor("Rite of Ascension", 1, { timeout = 10000 }) then
        return false, "Rite of Ascension did not arrive after merging"
    end
    return true
end

local function farmRemains()
    local runs = 0
    while bot.inventory.count("Hallowed Remains") < 1 do
        runs = runs + 1
        if runs > MAX_RUNS then
            return false, "Hallowed Remains did not arrive after "
                .. MAX_RUNS .. " runs in ascendeclipse"
        end
        print(LABEL .. ": running ascendeclipse for Hallowed Remains"
            .. " (run " .. runs .. ")")
        local ok, err = runDungeon("ascendeclipse", {
            { "Enter", "Left", { "Fallen Star", "Blessless Deer" } },
            { "r1", "Left", { "Suffocated Light", "Imprisoned Fairy" } },
            { "r2", "Left", { "Moon Haze", "Sunset Knight" } },
            { "r3", "Left", { "Ascended Solstice", "Ascended Midnight" } },
        })
        if not ok then return false, err end
    end
    return true
end

local function main()
    local q = bot.quest(BADGE_QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return fail("quest " .. BADGE_QUEST .. " did not load: "
            .. tostring(why))
    end
    if Shared.chainCompleted(q) then
        print(LABEL .. ": already complete")
        return finish(true)
    end
    if (engine.player.level or 0) < 95 then
        print(LABEL .. ": level 95 needed, leveling first")
        Leveling.farm(95)
        if (engine.player.level or 0) < 95 then
            return fail("level 95 needed for quest " .. BADGE_QUEST)
        end
    end

    bot.drop.register(DROPS)

    local ok, err = victorOfTheFestival()
    if not ok then return fail(err) end

    ok, err = farmSliver("Sliver of Sunlight", 9304, "Solstice Sundew",
        "midnightsun", {
            { "Enter", "Left", { "Dying Light", "Shining Star" } },
            { "r1", "Left", { "Dawn Knight", "Shining Star" } },
            { "r2", "Left", { "Dying Light", "Dawn Knight" } },
            { "r3", "Left", { "Hollow Solstice" } },
        })
    if not ok then return fail(err) end

    ok, err = farmSliver("Sliver of Moonlight", 9303, "Midnight Moondrop",
        "solsticemoon", {
            { "Enter", "Left", {} },
            { "r1", "Left", { "Lunar Haze", "Faithless Deer" } },
            { "r2", "Left", { "Lunar Haze", "Shackled Fairy" } },
            { "r3", "Left", { "Hollow Midnight" } },
        })
    if not ok then return fail(err) end

    ok, err = mergeRite()
    if not ok then return fail(err) end

    ok, err = farmRemains()
    if not ok then return fail(err) end

    ok, err = runQuest(BADGE_QUEST, {}, { register_rewards = true })
    if not ok then return fail(err) end
    return finish(true)
end

M.main = main

if IS_MAIN then
    main()
end

return M
