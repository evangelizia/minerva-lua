--- name: Void Aura (Daily)
--- keywords: void aura, daily, 8652, 8653, encroaching shadows, glimpse into the dark, glacial pinion, hydra eyeball, flibbitigiblets, kraken doubloon, nsod

-- Void Aura dailies, ported from CoreDailies.NSoDDaily in
-- refs/skua-scripts. The Encroaching Shadows (8653, level 75) pays 50
-- Void Aura for a Glacial Pinion off Warlord Icewing in icewing, 3
-- Hydra Eyeballs off Hydra Head 90 in hydrachallenge and
-- Flibbitigiblets off Flibbitiestgibbet in voidflibbi. Glimpse Into
-- The Dark (8652, members only) pays 100 Void Aura for Ancient
-- Trigora's Horns in ancienttrigoras r2a, Graveclaw's Broken Axe in
-- gravechallenge r19 and 13 Kraken Doubloons off Chaos Kraken in
-- chaoskraken. When quest 3119 has been completed before, its
-- repeatable turn-in pays 4 Doubloons a kill; otherwise they drop
-- directly. Each quest turns in once a day, so another run the same
-- day reports it already done. Fights use the equipped class (no
-- class swaps, as in the other ports): bring a solo-capable one for
-- the bosses. The repeatable Void Aura methods (4432/4438/4439) live
-- in bots/farm/void-aura.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local LABEL = "Void Aura (Daily)"
local VOID_AURA = "Void Aura"
local KRAKEN_QUEST = 3119
local KRAKEN_DOUBLOON = "Kraken Doubloon"
local KRAKEN_QTY = 13

local ENCROACHING = {
    id = 8653,
    label = "The Encroaching Shadows",
    steps = {
        { map = "icewing", monster = "Warlord Icewing",
            item = "Glacial Pinion", qty = 1 },
        { map = "hydrachallenge", monster = "Hydra Head 90",
            item = "Hydra Eyeball", qty = 3 },
        { map = "voidflibbi", monster = "Flibbitiestgibbet",
            item = "Flibbitigiblets", qty = 1 },
    },
}

local function huntKraken(q)
    if Shared.ensureBag(KRAKEN_DOUBLOON, KRAKEN_QTY) then return true end
    local q3119 = bot.quest(KRAKEN_QUEST)
    local known = q3119.ensureKnown()
    if known and Shared.chainCompleted(q3119) then
        print(LABEL .. ": getting " .. KRAKEN_DOUBLOON .. " via quest "
            .. KRAKEN_QUEST)
        return Shared.cycleQuest(KRAKEN_QUEST, KRAKEN_DOUBLOON, KRAKEN_QTY,
            nil, function()
                local ok, err = Shared.huntMonster("chaoskraken",
                    "Chaos Kraken", "Kraken Keelhauled", 1,
                    { timeout = false, temp = true, quest = q3119 })
                if not ok then return false, err end
                return true
            end)
    end
    return Shared.huntMonster("chaoskraken", "Chaos Kraken",
        KRAKEN_DOUBLOON, KRAKEN_QTY, { timeout = false, quest = q })
end

local GLIMPSE = {
    id = 8652,
    label = "Glimpse Into The Dark",
    members = true,
    steps = {
        { run = huntKraken, item = KRAKEN_DOUBLOON },
        { map = "ancienttrigoras", cell = "r2a", pad = "Left",
            monster = "Ancient Trigoras", item = "Ancient Trigora's Horns",
            qty = 3 },
        { map = "gravechallenge", cell = "r19", pad = "Left",
            monster = "Graveclaw the Destroyer",
            item = "Graveclaw's Broken Axe", qty = 1 },
    },
}

local function runDaily(spec)
    local q = bot.quest(spec.id)
    local known, why = q.ensureKnown()
    if not known then
        return false, "quest " .. spec.id .. " did not load: " .. tostring(why)
    end
    if (q.isDailyComplete and q.isDailyComplete()) or q.isCompleted() then
        print(LABEL .. ": " .. spec.label .. " is already done today")
        return true
    end
    local accepted, acceptErr = q.accept()
    if not accepted then
        local text = tostring(acceptErr):lower()
        if q.status() == "completed"
            or text:find("already completed", 1, true)
            or text:find("today", 1, true)
            or text:find("tomorrow", 1, true)
            or text:find("once a day", 1, true)
            or text:find("daily", 1, true) then
            print(LABEL .. ": " .. spec.label .. " is already done today")
            return true
        end
        return false, "quest " .. spec.id .. " did not accept: "
            .. tostring(acceptErr)
    end
    print(LABEL .. ": " .. spec.label .. " (quest " .. spec.id .. ")")
    bot.drop.add(VOID_AURA)
    for _, step in ipairs(spec.steps) do
        local ok, err
        if step.run then
            ok, err = step.run(q)
        else
            Shared.ensureBag(step.item, step.qty)
            if bot.inventory.count(step.item) >= step.qty then
                ok = true
            elseif step.cell then
                ok, err = Shared.huntInCell(step.map, step.cell,
                    step.pad or "Left", step.monster, step.item, step.qty,
                    { timeout = false, quest = q })
            else
                ok, err = Shared.huntMonster(step.map, step.monster,
                    step.item, step.qty, { timeout = false, quest = q })
            end
        end
        if not ok then
            return false, spec.label .. " " .. tostring(step.item or "step")
                .. " failed: " .. tostring(err)
        end
    end
    local before = bot.inventory.count(VOID_AURA)
    local turned, turnErr = Shared.turnIn(q)
    if not turned then
        if tostring(turnErr):lower():find("missing badge", 1, true) then
            print(LABEL .. ": " .. spec.label .. " is already done today")
            return true
        end
        return false, spec.label .. " turn-in failed: " .. tostring(turnErr)
    end
    print(LABEL .. ": " .. spec.label .. " +"
        .. (bot.inventory.count(VOID_AURA) - before) .. " Void Aura (holding "
        .. bot.inventory.count(VOID_AURA) .. ")")
    return true
end

function M.main()
    bot.inventory.ensureBank()
    local stored = bot.inventory.count(VOID_AURA, "bank")
    if stored > 0 then
        print(LABEL .. ": withdrawing " .. stored .. " from the bank")
        Shared.withdrawBank(VOID_AURA)
    end
    local before = bot.inventory.count(VOID_AURA)
    local dailies = {}
    if engine.player.upgraded then
        dailies[#dailies + 1] = GLIMPSE
    else
        print(LABEL .. ": " .. GLIMPSE.label .. " skipped, members only")
    end
    dailies[#dailies + 1] = ENCROACHING
    local failed = false
    for _, spec in ipairs(dailies) do
        local ok, err = runDaily(spec)
        if not ok then
            print(LABEL .. ": " .. tostring(err))
            failed = true
        end
    end
    print(LABEL .. ": +" .. (bot.inventory.count(VOID_AURA) - before)
        .. " Void Aura today (holding " .. bot.inventory.count(VOID_AURA) .. ")")
    return not failed
end

if IS_MAIN then
    M.main()
end

return M
