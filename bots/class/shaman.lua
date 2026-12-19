--- name: Shaman Class
--- keywords: shaman, class, arcangrove rep, color custom
--- select[Rank up to 10]: Yes, No

-- Shaman class unlock, ported from
-- Other/Classes/REP-based/Shaman.cs (GetShaman) in
-- refs/skua-scripts: buy the class (item 5765) from the
-- Arcangrove Rep Shop (214 in arcangrove) and rank it to 10.
-- Cross-checked against the wiki (tools/aqw-wiki: Shaman):
-- 0 AC, requires Arcangrove rank 10. Skua assumes the rank
-- already; this port farms it first (bots/rep/arcangrove), the
-- way the Eternal Inversionist port farms Eternal rank 10.
--
-- Reused instead of reimplemented: the Arcangrove reputation
-- farm, the merge buy (lib/shared), and the class rank-up farm
-- (bots/farm/rank-up-class).
--
-- M.getShaman(opts) is exported for scripts that need the
-- class; opts.rankUp (default true) ranks it to 10 after buying,
-- and also ranks an already-owned copy.

local IS_MAIN = bot.isMain()

local M = {}
local Shared = require("lib.shared")
local RankUp = require("bots.farm.rank-up-class")
local ArcangroveRep = require("bots.rep.arcangrove")

local CLASS = "Shaman"
local CLASS_ITEM = 5765
local SHOP = 214
local SHOP_MAP = "arcangrove"
local REP_RANK = 10

local function input(name, fallback)
    local value = MINERVA.inputs[name]
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function owned()
    return bot.inventory.owns(CLASS_ITEM)
        or bot.inventory.owns(CLASS)
end

function M.getShaman(opts)
    opts = opts or {}
    local rankUp = opts.rankUp ~= false

    if owned() then
        print("Shaman: already owned")
        if rankUp and not RankUp.rankUpClass(CLASS, { label = "Shaman" }) then
            return false, "Shaman owned but rank 10 not reached"
        end
        return true
    end

    if bot.faction("Arcangrove").rank < REP_RANK then
        if not ArcangroveRep.main(REP_RANK) then
            return false, "Arcangrove rank " .. REP_RANK .. " not reached"
        end
    end

    local bought, buyErr = Shared.buyAndWait(SHOP, SHOP_MAP, CLASS_ITEM, 1)
    if not bought then
        return false, "could not buy the class: " .. tostring(buyErr)
    end
    print("Shaman: acquired")

    if rankUp and not RankUp.rankUpClass(CLASS, { label = "Shaman" }) then
        return false, "Shaman acquired but rank 10 not reached"
    end
    return true
end

M.acquire = M.getShaman

function M.main()
    local ok, err = M.getShaman({
        rankUp = input("Rank up to 10", "Yes") == "Yes",
    })
    if not ok then
        print("Shaman: " .. tostring(err))
        print("Shaman: not acquired")
    end
    return ok
end

if IS_MAIN then
    M.main()
end

return M
