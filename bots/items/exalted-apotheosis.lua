--- name: Exalted Apotheosis
--- keywords: exalted apotheosis, apotheosis, exaltia, weapon, penultima, unity, insignia, timeinn

-- Exalted Apotheosis, ported from
-- Other/Weapons/ExaltedApotheosisPreReqs.cs (PreReqs) in
-- refs/skua-scripts: the Exaltia weapon chain at shop 2010
-- in timeinn, Alpha pair up through Omega, Ultima, Exalted
-- Unity and Exalted Penultima to Exalted Apotheosis (base
-- level 95). Costs cross-checked live against shop 2010
-- (minerva-dbg): every tier from Omega up turns in Ultra
-- insignias on top of the pair below it.
--
-- Reused instead of reimplemented: leveling to 95
-- (bots/farm/leveling) and the Exaltia merge buy with its
-- taught palace-material hunts (bots/farm/merges/exaltia).
--
-- The insignias are the long pole and they are daily: the
-- Ultra Ezrajal/Warden/Engineer quests pay one insignia a
-- day each, and the chain from scratch consumes Ezrajal
-- x24, Warden x24 and Engineer x16 (less for tiers already
-- owned). There is no Ultra boss farm in Minerva yet, so
-- the insignia check runs first and stops with the counts
-- and days missing instead of burning hours on weapon
-- materials for a merge that cannot turn in yet. Skua's
-- class swaps are not ported: fights use the equipped
-- class, so bring a suitable one for the timeinn bosses.

local IS_MAIN = bot.isMain()

local M = {}
local Leveling = require("bots.farm.leveling")
local Exaltia = require("bots.farm.merges.exaltia")

local ITEM = "Exalted Apotheosis"
local LEVEL = 95

local EZRAJAL = "Ezrajal Insignia"
local WARDEN = "Warden Insignia"
local ENGINEER = "Engineer Insignia"

local function total(item)
    bot.inventory.ensureBank()
    return bot.inventory.count(item)
        + bot.inventory.count(item, "bank")
        + bot.inventory.count(item, "house")
end

local function ownsPair(a, b)
    return bot.inventory.owns(a) and bot.inventory.owns(b)
end

-- Insignias the remaining chain still consumes, crediting
-- tiers already merged: Omega pair Ezrajal x4, Ultima pair
-- Ezrajal x8/Warden x12, Unity x4 each, Penultima x4 each,
-- Apotheosis Ezrajal x4/Warden x4/Engineer x8.
local function insigniaNeeded()
    local need = { ezrajal = 24, warden = 24, engineer = 16 }
    if ownsPair("Apostate Omega", "Thaumaturgus Omega") then
        need.ezrajal = need.ezrajal - 4
    end
    if ownsPair("Apostate Ultima", "Thaumaturgus Ultima") then
        need.ezrajal = need.ezrajal - 8
        need.warden = need.warden - 12
    end
    if bot.inventory.owns("Exalted Unity") then
        need.ezrajal = need.ezrajal - 4
        need.warden = need.warden - 4
        need.engineer = need.engineer - 4
    end
    if bot.inventory.owns("Exalted Penultima") then
        need.ezrajal = need.ezrajal - 4
        need.warden = need.warden - 4
        need.engineer = need.engineer - 4
    end
    return need
end

function M.getExaltedApotheosis()
    if bot.inventory.owns(ITEM) then
        print("ExaltedApotheosis: already owned")
        return true
    end

    local need = insigniaNeeded()
    local held = {
        ezrajal = total(EZRAJAL),
        warden = total(WARDEN),
        engineer = total(ENGINEER),
    }
    local days = 0
    for _, kind in ipairs({ "ezrajal", "warden", "engineer" }) do
        if held[kind] < need[kind] then
            days = math.max(days, need[kind] - held[kind])
        end
    end
    if days > 0 then
        return false, "insignias short (" .. EZRAJAL .. " "
            .. held.ezrajal .. "/" .. need.ezrajal .. ", " .. WARDEN
            .. " " .. held.warden .. "/" .. need.warden .. ", "
            .. ENGINEER .. " " .. held.engineer .. "/" .. need.engineer
            .. "); the Ultra dailies pay one each per day, about "
            .. days .. " more day(s) of dailies first"
    end

    if (tonumber(bot.player.level) or 0) < LEVEL then
        print("ExaltedApotheosis: leveling to " .. LEVEL)
        Leveling.farm(LEVEL)
        if (tonumber(bot.player.level) or 0) < LEVEL then
            return false, "level did not reach " .. LEVEL
        end
    end

    local ok = Exaltia.buy(ITEM, 1)
    if not ok then
        return false, "could not merge or buy " .. ITEM
    end
    if not bot.inventory.owns(ITEM) then
        return false, ITEM .. " did not arrive after merging it"
    end
    print("ExaltedApotheosis: acquired")
    return true
end

M.acquire = M.getExaltedApotheosis

function M.main()
    local ok, err = M.getExaltedApotheosis()
    if not ok then
        print("ExaltedApotheosis: " .. tostring(err))
        print("ExaltedApotheosis: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
