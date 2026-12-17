--- name: Relic of Chaos
--- keywords: relic of chaos, relic, chaos, escherion, ultra chaos alteon, hydra, nation, nulgath, material
--- select[Boss]: Escherion, Ultra Chaos Alteon, Hydra Head 90
--- input[Quantity]: number, 13

-- Relic of Chaos is a temporary item for Supplies (2857). The standalone run
-- keeps Supplies accepted and farms the selected boss.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")

local RELIC = "Relic of Chaos"
local SUPPLIES_QUEST = 2857

M.STACK = 13

M.bosses = {
    Escherion = {
        map = "escherion",
        cell = "Boss",
        pad = "Left",
        monster = "Escherion",
        rules = "rules.escherion",
    },
    ["Ultra Chaos Alteon"] = {
        map = "ultraalteon",
        cell = "r10",
        pad = "Left",
        monster = "Ultra Chaos Alteon",
    },
    ["Hydra Head 90"] = {
        map = "hydrachallenge",
        cell = "h90",
        pad = "Left",
        monster = "Hydra Head 90",
    },
}

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function resolve(boss)
    if type(boss) == "table" then return boss end
    return M.bosses[boss]
end

local function ensureQuest()
    local q = bot.quest(SUPPLIES_QUEST)
    local known, why = q.ensureKnown()
    if not known then
        return nil, "quest " .. SUPPLIES_QUEST .. " did not load: "
            .. tostring(why)
    end
    if q.isAccepted() then return q end
    local accepted, err = q.accept()
    if not accepted then
        return nil, "quest " .. SUPPLIES_QUEST .. " did not accept: "
            .. tostring(err)
    end
    return q
end

function M.ensureQuest()
    return ensureQuest()
end

function M.hunt(boss, qty, opts)
    qty = qty or 1
    local source = resolve(boss)
    if not source then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end
    if source.rules then
        bot.combat.rules(source.monster, source.rules)
    end
    local ok, err = Shared.huntInCell(source.map, source.cell, source.pad,
        source.monster, RELIC, qty, opts)
    if not ok then
        return false, "Relic of Chaos hunt failed: " .. tostring(err)
    end
    if bot.inventory.count(RELIC) < qty then
        return false, "Relic of Chaos did not reach " .. qty
    end
    return true
end

function M.farm(boss, qty, opts)
    local source = resolve(boss)
    if not source then
        return false, "unknown Relic of Chaos boss: " .. tostring(boss)
    end
    local q, err = ensureQuest()
    if not q then return false, err end
    return M.hunt(source, qty, opts)
end

function M.main()
    local boss = input("Boss", "Escherion")
    local quantity = math.floor(tonumber(input("Quantity", "13")) or 13)
    if quantity < 1 then quantity = 1 end
    if quantity > M.STACK then quantity = M.STACK end
    if not M.bosses[boss] then
        print("Relic of Chaos: unknown Boss: " .. boss)
        return false
    end

    local have = bot.inventory.count(RELIC)
    if have >= quantity then
        print("Relic of Chaos: already have " .. have .. "/" .. quantity)
        return true
    end
    print("Relic of Chaos: " .. boss .. ", " .. have .. "/" .. quantity)

    local ok, err = M.farm(boss, quantity)
    if not ok then
        print("Relic of Chaos: " .. tostring(err))
        return false
    end
    print("Relic of Chaos: done " .. bot.inventory.count(RELIC) .. "/"
        .. quantity)
    return true
end

if IS_MAIN then
    M.main()
end

return M
